import 'dart:async';
import 'dart:io';

import 'package:keel_core/core/store/keel_store.dart';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:multiselect_field/multiselect_field.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_core/integrations/roadmap/roadmap_reading.dart';
import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_core/modules/automode/repository/automode_repository.dart';
import 'package:keel_core/modules/automode/service/ticket_reader.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/shared/shared.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/automode/model/automode_state.dart';
import 'package:keel_ui/src/modules/automode/model/automode_ticket_session.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';

/// El automode: escucha tickets de Linear e issues de GitHub asignados al
/// dueño, o las tareas libres de TASKS/ de un proyecto, los deja en una lista
/// esperando «Iniciar trabajo» y, al arrancar uno, abre una conversación de
/// Keel AI con el pedido de resolverlo; Keel AI lanza la sesión en el
/// proyecto hasta enviar el PR a revisión (una tarea, hasta donde lo pida el
/// workflow).
///
/// Solo lee los tickets. Revisa cada [pollEvery] mientras la app está abierta.
class AutomodeViewModel extends ViewModel<AutomodeState> {
  AutomodeViewModel({this.reader = const TicketReader()})
    : super(const AutomodeState());

  static const pollEvery = Duration(minutes: 5);
  static const _linearSecret = 'LINEAR_API_KEY';

  /// Cuántos arrancados se muestran por escucha para volver a su conversación.
  static const _recentStarted = 5;

  /// Cada cuánto se mira si se liberó un lugar para el siguiente de la cola.
  static const _pumpEvery = Duration(seconds: 20);

  /// Recién arrancado, el ticket cuenta como trabajándose aunque Keel AI
  /// todavía no haya empezado su turno: sin este margen, el siguiente de la
  /// cola arrancaba en el mismo instante y se pasaba del máximo.
  static const _startGrace = Duration(minutes: 2);

  final _repository = AutomodeRepository();
  final TicketReader reader;
  Future<bool> Function(AutomodeWatcher, AutomodeTicket, String)? claim;
  final _sharedOrigins = <String, String>{};

  Future<void> rememberSharedOrigins(Map<String, String> projects) async {
    await loaded;
    if (projects.entries.every((e) => _sharedOrigins[e.key] == e.value)) return;
    _sharedOrigins.addAll(projects);
    await KeelStore.instance!.put(
      'desktop_automode_shared_origins',
      _sharedOrigins,
    );
  }

  final _lastRead = <String, DateTime>{};
  final _launching = <String>{};
  final _rules = <String, Map<String, dynamic>>{};
  Timer? _timer;
  Timer? _pumpTimer;

  /// Loads once: reactive_notifier runs init() again when the node reached
  /// this ViewModel before the UI mounted it.
  Future<void> get loaded => _loaded ??= _load();
  Future<void>? _loaded;

  @override
  void init() {
    unawaited(loaded);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pumpTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final savedOrigins = await KeelStore.instance!.get(
      'desktop_automode_shared_origins',
    );
    if (savedOrigins != null) {
      _sharedOrigins.addAll(savedOrigins.cast<String, String>());
    }
    final watchers = await _repository.loadWatchers();
    for (final watcher in watchers) {
      final settings = await KeelStore.instance!.get(
        'desktop_automode_rule_${watcher.id}',
      );
      if (settings != null) _rules[watcher.id] = settings;
    }
    final tickets = await _repository.loadTickets();
    final reviews =
        (await KeelStore.instance!.get(
          'desktop_automode_review_status',
        ))?.cast<String, String>() ??
        {};
    final maxParallel = await _repository.loadMaxParallel();
    updateState(
      data.copyWith(
        watchers: watchers,
        tickets: tickets,
        maxParallel: maxParallel,
        reviews: reviews,
      ),
    );
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(poll(dueOnly: true)),
    );
    _pumpTimer = Timer.periodic(_pumpEvery, (_) => unawaited(_pump()));
    unawaited(poll());
  }

  /// Los tickets esperando en todas las escuchas: el número de la barra.
  int get waitingCount => data.tickets
      .where((ticket) => ticket.status == AutomodeTicketStatus.waiting)
      .length;

  /// Las escuchas listas para dibujar.
  List<AutomodeWatcherView> get watcherViews => [
    for (final watcher in data.watchers)
      AutomodeWatcherView(
        watcher: watcher,
        projectName: _projectName(watcher.keelProjectId),
        filterLabel: [
          _filterLabel(watcher),
          if (_rules[watcher.id]?['branch'] case final String branch
              when branch.isNotEmpty)
            '⎇ $branch',
          if (_rules[watcher.id]?['workflow'] case final String workflow
              when workflow.isNotEmpty)
            workflow,
        ].join(' · '),
        error: data.errors[watcher.id] ?? '',
        waiting: _ticketsOf(watcher, AutomodeTicketStatus.waiting)
          ..sort((a, b) => b.detectedAt.compareTo(a.detectedAt)),
        queued: _queueOrder(_ticketsOf(watcher, AutomodeTicketStatus.queued)),
        working: [
          for (final ticket in _ticketsOf(
            watcher,
            AutomodeTicketStatus.started,
          ))
            if (isWorking(ticket)) ticket,
        ],
        stopped: _recent([
          for (final ticket in _ticketsOf(
            watcher,
            AutomodeTicketStatus.started,
          ))
            if (canRequeue(ticket)) ticket,
        ]),
        started: _recent([
          for (final ticket in _ticketsOf(
            watcher,
            AutomodeTicketStatus.started,
          ))
            if (!isWorking(ticket) && !canRequeue(ticket)) ticket,
        ]),
      ),
  ];

  List<AutomodeTicket> _ticketsOf(
    AutomodeWatcher watcher,
    AutomodeTicketStatus status,
  ) => [
    for (final ticket in data.tickets)
      if (ticket.watcherId == watcher.id && ticket.status == status) ticket,
  ];

  /// Los últimos arrancados primero, hasta [_recentStarted].
  List<AutomodeTicket> _recent(List<AutomodeTicket> tickets) =>
      (tickets..sort(
            (a, b) => (b.startedAt ?? b.detectedAt).compareTo(
              a.startedAt ?? a.detectedAt,
            ),
          ))
          .take(_recentStarted)
          .toList();

  List<AutomodeTicket> _queueOrder(List<AutomodeTicket> queued) => queued
    ..sort(
      (a, b) =>
          (a.startedAt ?? a.detectedAt).compareTo(b.startedAt ?? b.detectedAt),
    );

  /// Si el trabajo de un ticket arrancado sigue en curso: su conversación de
  /// Keel AI está en un turno, o la sesión que abrió para el ticket (la que
  /// tiene su código en el pedido) sigue abierta. Recién arrancado cuenta
  /// como en curso aunque todavía no se vea ninguna de las dos.
  bool isWorking(AutomodeTicket ticket) {
    if (ticket.status != AutomodeTicketStatus.started) return false;
    final startedAt = ticket.startedAt;
    if (startedAt != null &&
        DateTime.now().difference(startedAt) < _startGrace) {
      return true;
    }
    final conversation = AgentsService.instance.notifier.data.agents
        .where((agent) => agent.id == ticket.keelAiAgentId)
        .firstOrNull;
    if (conversation?.isStreaming ?? false) return true;
    final watcher = data.watchers
        .where((entry) => entry.id == ticket.watcherId)
        .firstOrNull;
    final project = ProjectsService.instance.notifier.data.projects
        .where((entry) => entry.id == watcher?.keelProjectId)
        .firstOrNull;
    return project?.sessions.any(
          (session) =>
              session.status == SessionStatus.running &&
              ticket.isRequestedBy(session.request) &&
              (startedAt == null || !session.createdAt.isBefore(startedAt)),
        ) ??
        false;
  }

  /// Si un ticket arrancado paró sin que se detectara un PR. Una tarea de
  /// TASKS/ no entra: su archivo manda, y no lleva PR obligatorio.
  bool canRequeue(AutomodeTicket ticket) =>
      ticket.status == AutomodeTicketStatus.started &&
      ticket.source != TicketSource.tasks &&
      !data.reviews.containsKey(ticket.id) &&
      !isWorking(ticket);

  /// Cuántos tickets se están trabajando ahora, en todas las escuchas.
  int get workingCount => data.tickets.where(isWorking).length;

  /// Cambia el máximo en paralelo; si subió, arranca lo que esperaba.
  Future<void> setMaxParallel(int value) async {
    final next = value.clamp(1, 10);
    await _repository.saveMaxParallel(next);
    updateState(data.copyWith(maxParallel: next));
    await _pump();
  }

  /// Arranca los de la cola, en orden, mientras haya lugar.
  Future<void> _pump() async {
    final queued = _queueOrder([
      for (final ticket in data.tickets)
        if (ticket.status == AutomodeTicketStatus.queued) ticket,
    ]);
    for (final ticket in queued) {
      if (workingCount >= data.maxParallel) return;
      await _launch(ticket, openConversation: false);
    }
  }

  /// Los proyectos donde se puede trabajar un ticket: id y nombre.
  List<({String id, String name})> get projectOptions => [
    for (final project in ProjectsService.instance.notifier.data.projects)
      (id: project.id, name: project.name),
  ];

  String get _linearKey =>
      SecretsService.instance.notifier.valuesFor([
        _linearSecret,
      ])[_linearSecret] ??
      '';

  /// Al abrir el alta o cambiar de fuente: trae los equipos de Linear o los
  /// repos de GitHub que existen. Los labels se traen al elegir uno.
  Future<void> loadSourceOptions(TicketSource source) async {
    updateState(
      data.copyWith(
        loadingOptions: true,
        optionsError: '',
        sourceOptions: const [],
        labelOptions: const [],
        stateOptions: const [],
      ),
    );
    final sources = switch (source) {
      TicketSource.linear => await reader.linearTeams(_linearKey),
      TicketSource.github => await reader.githubRepos(),
      TicketSource.tasks => Ok<List<String>, String>(const []),
    };
    updateState(
      data.copyWith(
        loadingOptions: false,
        sourceOptions: sources.when(ok: (names) => names, err: (_) => const []),
        optionsError: sources.when(ok: (_) => '', err: (message) => message),
      ),
    );
  }

  /// Los labels del equipo de Linear o del repo de GitHub elegido.
  Future<void> loadLabels(TicketSource source, String name) async {
    if (name.trim().isEmpty) {
      updateState(
        data.copyWith(labelOptions: const [], stateOptions: const []),
      );
      return;
    }
    final states = switch (source) {
      TicketSource.linear => await reader.linearStates(_linearKey, name),
      TicketSource.github ||
      TicketSource.tasks => Ok<List<String>, String>(const []),
    };
    final labels = switch (source) {
      TicketSource.linear => await reader.linearLabels(_linearKey, name),
      TicketSource.github => await reader.githubLabels(name),
      TicketSource.tasks => Ok<List<String>, String>(const []),
    };
    updateState(
      data.copyWith(
        labelOptions: labels.when(ok: (names) => names, err: (_) => const []),
        stateOptions: states.when(ok: (names) => names, err: (_) => const []),
      ),
    );
  }

  /// Lo que ofrece el selector de proyecto o repo, con búsqueda.
  List<Choice<String>> get sourceChoices => [
    for (final name in data.sourceOptions) Choice(name, name, metadata: name),
  ];

  /// Lo que ofrece el selector de estados de Linear, con búsqueda.
  List<Choice<String>> get stateChoices => [
    for (final name in data.stateOptions) Choice(name, name, metadata: name),
  ];

  /// Lo que ofrece el selector de labels, con búsqueda.
  List<Choice<String>> get labelChoices => [
    for (final name in data.labelOptions) Choice(name, name, metadata: name),
  ];

  /// Lee todas las escuchas activas y pone al día la lista.
  Future<void> poll({bool dueOnly = false}) async {
    if (data.polling) return;
    updateState(data.copyWith(polling: true));
    for (final watcher in data.watchers.where((entry) => entry.enabled)) {
      final interval =
          _rules[watcher.id]?['intervalMinutes'] as int? ?? pollEvery.inMinutes;
      final previous = _lastRead[watcher.id];
      final now = DateTime.now();
      if (dueOnly &&
          previous != null &&
          now.difference(previous).inMinutes < interval) {
        continue;
      }
      _lastRead[watcher.id] = now;
      updateState(
        data.copyWith(errors: Map.of(data.errors)..remove(watcher.id)),
      );
      final result = await reader.read(
        watcher,
        linearApiKey: watcher.source == TicketSource.linear ? _linearKey : '',
        projectPath: watcher.source == TicketSource.tasks
            ? _folderOf(watcher)
            : '',
      );
      if (!data.watchers.contains(watcher)) continue;
      await result.when(
        ok: (fetched) => _merge(watcher, fetched),
        err: (message) async => updateState(
          data.copyWith(errors: {...data.errors, watcher.id: message}),
        ),
      );
    }
    updateState(data.copyWith(polling: false, lastPollAt: DateTime.now()));
    await _pump();
  }

  /// Suma lo nuevo como «esperando», actualiza lo que sigue esperando y saca
  /// de la lista lo que ya no está asignado o se cerró. Lo arrancado y lo
  /// descartado queda: lo primero es historia, lo segundo no vuelve.
  Future<void> _merge(
    AutomodeWatcher watcher,
    List<FetchedTicket> fetched,
  ) async {
    final byId = {for (final ticket in data.tickets) ticket.id: ticket};
    final seen = <String>{};
    final next = [...data.tickets];
    for (final item in fetched) {
      final id = '${watcher.id}:${item.key}';
      seen.add(id);
      final known = byId[id];
      if (known == null) {
        final ticket = AutomodeTicket(
          id: id,
          watcherId: watcher.id,
          source: watcher.source,
          key: item.key,
          title: item.title,
          body: item.body,
          url: item.url,
          labels: item.labels,
          detectedAt: DateTime.now(),
        );
        next.add(ticket);
        await _repository.saveTicket(ticket);
      } else if (known.status == AutomodeTicketStatus.waiting ||
          known.status == AutomodeTicketStatus.queued) {
        final updated = known.copyWith(
          title: item.title,
          body: item.body,
          url: item.url,
          labels: item.labels,
        );
        next[next.indexOf(known)] = updated;
        await _repository.saveTicket(updated);
      }
    }
    final gone = [
      for (final ticket in next)
        if (ticket.watcherId == watcher.id &&
            (ticket.status == AutomodeTicketStatus.waiting ||
                ticket.status == AutomodeTicketStatus.queued) &&
            !seen.contains(ticket.id))
          ticket,
    ];
    for (final ticket in gone) {
      next.remove(ticket);
      await _repository.deleteTicket(ticket.id);
    }
    updateState(data.copyWith(tickets: next));
    if (watcher.autoStart) {
      for (final ticket in next.where(
        (entry) =>
            entry.watcherId == watcher.id &&
            entry.status == AutomodeTicketStatus.waiting,
      )) {
        await start(ticket, openConversation: false);
      }
    }
  }

  Future<void> reviewStatus(String ticketId, String status) async {
    await loaded;
    if (data.reviews[ticketId] == status) return;
    final reviews = {...data.reviews, ticketId: status};
    updateState(data.copyWith(reviews: reviews));
    await KeelStore.instance!.put('desktop_automode_review_status', reviews);
  }

  Map<String, Object?> sharedRuleFilters(String id) {
    final w = data.watchers.firstWhere((w) => w.id == id);
    return {
      'githubRepo': w.githubRepo,
      'linearTeam': w.linearTeam,
      'labels': w.labels,
      'states': w.states,
      'labelsMatchAll': w.labelsMatchAll,
      'autoStart': w.autoStart,
      'workflow': _rules[id]?['workflow'] ?? '',
      'branch': _rules[id]?['branch'] ?? '',
      'intervalMinutes': _rules[id]?['intervalMinutes'] ?? pollEvery.inMinutes,
    };
  }

  Future<Map<String, Object?>> remoteAction(
    Map<String, Object?> payload, {
    required String projectId,
    required String origin,
    required String node,
  }) async {
    await loaded;
    await rememberSharedOrigins({projectId: origin});
    final action = payload['action'];
    final id = action == 'save'
        ? (payload['watcher'] as Map)['id']
        : payload['id'];
    final existing = data.watchers.where((w) => w.id == id).firstOrNull;
    if (existing != null && existing.keelProjectId != projectId) {
      throw StateError('Project mismatch');
    }
    switch (action) {
      case 'options':
        final source = TicketSource.values.byName(payload['source'] as String);
        final scope = (payload['scopeName'] as String? ?? '').trim();
        // TASKS/ no tiene equipo, repo, estados ni labels que elegir.
        if (source == TicketSource.tasks) {
          if (scope.isNotEmpty) throw StateError('Unknown team or repository');
          return {
            'nodeId': node,
            'teams': <String>[],
            'repos': <String>[],
            'states': <String>[],
            'labels': <String>[],
          };
        }
        final scopes = source == TicketSource.linear
            ? await reader.linearTeams(_linearKey)
            : await reader.githubRepos();
        List<String> names(Result<List<String>, String> result) => result.when(
          ok: (values) => values,
          err: (why) => throw StateError(why),
        );
        final choices = names(scopes);
        if (scope.isNotEmpty && !choices.contains(scope))
          throw StateError('Unknown team or repository');
        return {
          'nodeId': node,
          'teams': source == TicketSource.linear ? choices : <String>[],
          'repos': source == TicketSource.github ? choices : <String>[],
          'states': scope.isEmpty || source == TicketSource.github
              ? <String>[]
              : names(await reader.linearStates(_linearKey, scope)),
          'labels': scope.isEmpty
              ? <String>[]
              : names(
                  source == TicketSource.github
                      ? await reader.githubLabels(scope)
                      : await reader.linearLabels(_linearKey, scope),
                ),
        };
      case 'status':
        break;
      case 'save':
        final raw = Map<String, dynamic>.from(payload['watcher'] as Map);
        if (raw['keelProjectId'] != projectId ||
            id is! String ||
            id.isEmpty ||
            !TicketSource.values.any((s) => s.name == raw['source'])) {
          throw const FormatException('Invalid watcher');
        }
        final watcher = AutomodeWatcher.fromJson(raw);
        if (watcher.source == TicketSource.github &&
            !RegExp(r'^[\w.-]+/[\w.-]+$').hasMatch(watcher.githubRepo)) {
          throw const FormatException('Invalid repository');
        }
        if (watcher.source == TicketSource.tasks &&
            (watcher.githubRepo.isNotEmpty ||
                watcher.linearTeam.isNotEmpty ||
                watcher.labels.isNotEmpty ||
                watcher.states.isNotEmpty)) {
          throw const FormatException('Tasks watchers take no filters');
        }
        final branch = (raw['branch'] as String? ?? '').trim();
        if (branch.isNotEmpty &&
            (branch.startsWith('-') ||
                (await Process.run('git', [
                      'check-ref-format',
                      'refs/heads/$branch',
                    ])).exitCode !=
                    0)) {
          throw const FormatException('Invalid branch');
        }
        if (existing != null &&
            (existing.source != watcher.source ||
                watcher.githubRepo != existing.githubRepo)) {
          throw StateError('Source mismatch');
        }
        final interval = raw['intervalMinutes'] ?? pollEvery.inMinutes;
        if (interval is! int || interval < 1 || interval > 1440) {
          throw const FormatException('Invalid polling interval');
        }
        final settings = {
          'intervalMinutes': interval,
          'branch': branch,
          'workflow': (raw['workflow'] as String? ?? '').trim(),
          'origin': origin,
          'node': node,
        };
        await KeelStore.instance!.put('desktop_automode_rule_$id', settings);
        _rules[id] = settings;
        await _repository.saveWatcher(watcher);
        updateState(
          data.copyWith(
            watchers: [
              for (final w in data.watchers)
                if (w.id != id) w,
              watcher,
            ],
          ),
        );
        unawaited(poll());
      case 'pause' || 'resume':
        if (existing == null) throw StateError('Missing watcher');
        await setEnabled(existing, action == 'resume');
        if (action == 'resume') unawaited(poll());
      case 'remove':
        if (existing == null) break;
        await removeWatcher(existing);
      default:
        throw const FormatException('Unsupported action');
    }
    final watchers = data.watchers.where((w) => w.keelProjectId == projectId);
    final ids = watchers.map((w) => w.id).toSet();
    return {
      'automodeVersion': 2,
      'nodeId': node,
      'watchers': [
        for (final w in watchers)
          {
            ...w.toJson(),
            'intervalMinutes':
                _rules[w.id]?['intervalMinutes'] ?? pollEvery.inMinutes,
            'branch': _rules[w.id]?['branch'] ?? '',
            'workflow': _rules[w.id]?['workflow'] ?? '',
            'owner': node,
          },
      ],
      'errors': {
        for (final w in watchers)
          if (data.errors.containsKey(w.id)) w.id: data.errors[w.id],
      },
      'tickets': [
        for (final t in data.tickets)
          if (ids.contains(t.watcherId))
            {
              ...t.toJson(),
              if (t.status == AutomodeTicketStatus.started)
                'reviewStatus': data.reviews[t.id] ?? 'Awaiting PR',
            },
      ],
    };
  }

  /// «Iniciar trabajo»: si hay lugar dentro del máximo en paralelo, arranca
  /// ya; si no, el ticket entra a la cola y arranca solo cuando se libere
  /// uno. Con [openConversation] la columna muestra la conversación; el
  /// arranque automático no le roba la vista a nadie.
  Future<void> start(
    AutomodeTicket ticket, {
    bool openConversation = true,
  }) async {
    if (workingCount >= data.maxParallel) {
      await _replaceTicket(
        ticket.copyWith(
          status: AutomodeTicketStatus.queued,
          startedAt: DateTime.now(),
        ),
      );
      return;
    }
    await _launch(ticket, openConversation: openConversation);
  }

  /// Saca un ticket de la cola y lo devuelve a la lista de espera.
  Future<void> unqueue(AutomodeTicket ticket) =>
      _replaceTicket(ticket.copyWith(status: AutomodeTicketStatus.waiting));

  /// Devuelve al final de la cola un ticket que paró sin PR. Lo pide la
  /// persona: si fuera solo, cancelarlo lo volvería a arrancar.
  Future<void> requeue(AutomodeTicket ticket) async {
    if (!canRequeue(ticket)) return;
    await _replaceTicket(
      ticket.copyWith(
        status: AutomodeTicketStatus.queued,
        startedAt: DateTime.now(),
      ),
    );
  }

  Future<void> _launch(
    AutomodeTicket ticket, {
    required bool openConversation,
  }) async {
    final watcher = data.watchers
        .where((entry) => entry.id == ticket.watcherId)
        .firstOrNull;
    if (watcher == null || !watcher.enabled || !_launching.add(ticket.id)) {
      return;
    }
    try {
      final settings = _rules[watcher.id] ?? {};
      final branch = settings['branch'] as String? ?? '';
      if (branch.isNotEmpty) {
        final folder = ProjectsService.instance.notifier.workingDirectoryOf(
          watcher.keelProjectId,
        );
        if (folder == null || folder.isEmpty) {
          throw StateError('Missing working directory');
        }
        final current = await Process.run('git', [
          '-C',
          folder,
          'symbolic-ref',
          '--short',
          'HEAD',
        ]);
        if (current.exitCode != 0 ||
            current.stdout.toString().trim() != branch) {
          throw StateError('Expected checkout on $branch');
        }
      }
      final isTask = watcher.source == TicketSource.tasks;
      // Una tarea no pasa por el claim remoto: TASKS/ es la libreta local de
      // este nodo y su propio archivo es el candado (ver abajo).
      if (!isTask) {
        if (settings['origin'] ?? _sharedOrigins[watcher.keelProjectId]
            case final String origin) {
          if (await claim?.call(watcher, ticket, origin) != true) {
            throw StateError('Waiting for ticket claim on the selected node');
          }
        }
      }
      if (!data.watchers.any((w) => w.id == watcher.id && w.enabled)) return;
      // Antes de abrir nada: si otro ya la tomó, no se lanza ni queda una
      // conversación vacía; la próxima lectura la saca de la lista.
      if (isTask) {
        startRoadmapTask(
          _folderOf(watcher),
          ticket.key,
        ).when(ok: (_) {}, err: (why) => throw StateError(why));
      }
      final agentId = await openKeelAiConversation();
      if (agentId == null) {
        if (isTask) {
          throw StateError(
            'Keel AI is unavailable; ${ticket.url} was left en-curso',
          );
        }
        return;
      }
      final started = ticket.copyWith(
        status: AutomodeTicketStatus.started,
        keelAiAgentId: agentId,
        startedAt: DateTime.now(),
      );
      await _replaceTicket(started);
      sendToKeelAi(agentId, _request(ticket, watcher, settings));
      if (openConversation) openTicketConversation(started);
    } catch (e) {
      updateState(data.copyWith(errors: {...data.errors, watcher.id: '$e'}));
    } finally {
      _launching.remove(ticket.id);
    }
  }

  /// El pedido que recibe Keel AI. Un ticket de Linear o GitHub llega hasta
  /// el PR listo para CodeRabbit; una tarea de TASKS/ llega hasta donde lo
  /// pida el workflow de la escucha, sin PR obligatorio.
  String _request(
    AutomodeTicket ticket,
    AutomodeWatcher watcher,
    Map<String, dynamic> settings,
  ) {
    final branch = settings['branch'] as String? ?? '';
    final workflow = '${settings['workflow'] ?? ''}';
    final project = _projectName(watcher.keelProjectId);
    final opening = 'Su pedido empieza con «${ticket.key} — ${ticket.title}».';
    return switch (watcher.source) {
      TicketSource.tasks => [
        'Trabaja la tarea ${ticket.key} — ${ticket.title} de TASKS/ en #$project.',
        'Abre la sesión con open_project_session. $opening',
        if (branch.isNotEmpty) 'Crea un worktree para la tarea desde $branch.',
        if (workflow.isNotEmpty) 'Workflow: $workflow.',
        'Pásale la tarea completa y trabájala hasta donde lo pida el workflow. Keel ya la marcó en-curso en su archivo; la marca de hecho la pone el flujo según su regla.',
        'Tarea ${ticket.url}:\n${ticket.body}',
      ],
      TicketSource.linear || TicketSource.github => [
        'Resolvé el ticket ${ticket.key} — ${ticket.title} en #$project.',
        'Abrí la sesión con open_project_session. $opening',
        if (branch.isNotEmpty)
          'Creá un worktree para el ticket desde $branch y usá $branch como base del PR.',
        if (workflow.isNotEmpty) 'Workflow: $workflow.',
        'Al terminar, publicá el PR listo para revisión con la clave del ticket en el título, devolvé su enlace en el resultado para que Keel solicite la revisión a CodeRabbit. Si falla, informá el bloqueo. No hagas merge.',
        'Ticket de solo lectura: ${ticket.url}\n${ticket.body}',
      ],
    }.join('\n');
  }

  /// Abre una conversación nueva de Keel AI. Null solo si su perfil todavía
  /// no existe.
  @visibleForTesting
  Future<String?> openKeelAiConversation() async {
    final agents = AgentsService.instance.notifier;
    await agents.ready;
    return agents.startNewKeelAiSession();
  }

  /// Le manda el pedido a la conversación, sin esperar el turno.
  @visibleForTesting
  void sendToKeelAi(String agentId, String request) =>
      unawaited(AgentsService.instance.notifier.sendMessage(agentId, request));

  /// Vuelve a la conversación de Keel AI de un ticket arrancado.
  void openTicketConversation(AutomodeTicket ticket) {
    if (ticket.keelAiAgentId.isEmpty) return;
    final dock = DockService.instance.notifier;
    dock.selectKeelAiConversation(ticket.keelAiAgentId);
    dock.show(DockPanel.keelAi);
  }

  Future<void> dismiss(AutomodeTicket ticket) =>
      _replaceTicket(ticket.copyWith(status: AutomodeTicketStatus.dismissed));

  /// Abre el formulario de [watcher] en su lugar, con todo cargado.
  void beginEdit(AutomodeWatcher watcher) =>
      updateState(data.copyWith(editingWatcherId: watcher.id));

  void endEdit() => updateState(data.copyWith(editingWatcherId: ''));

  /// Guarda una escucha desde el formulario: nueva, o [editingId] con sus
  /// cambios (conserva si estaba pausada). Devuelve el motivo si falta algo,
  /// o null si se guardó.
  Future<String?> saveWatcher({
    String editingId = '',
    required TicketSource source,
    required String keelProjectId,
    required String linearTeam,
    required String githubRepo,
    required List<String> labels,
    required List<String> states,
    required bool labelsMatchAll,
    required bool autoStart,
  }) async {
    if (keelProjectId.isEmpty) return 'project';
    if (source == TicketSource.github && githubRepo.trim().isEmpty) {
      return 'repo';
    }
    final previous = data.watchers
        .where((entry) => entry.id == editingId)
        .firstOrNull;
    final watcher = AutomodeWatcher(
      id: previous?.id ?? generateUuidV4(),
      source: source,
      keelProjectId: keelProjectId,
      linearTeam: linearTeam.trim(),
      githubRepo: githubRepo.trim(),
      labels: labels,
      states: states,
      labelsMatchAll: labelsMatchAll,
      autoStart: autoStart,
      enabled: previous?.enabled ?? true,
    );
    await _repository.saveWatcher(watcher);
    updateState(
      data.copyWith(
        watchers: previous == null
            ? [...data.watchers, watcher]
            : [
                for (final entry in data.watchers)
                  entry.id == watcher.id ? watcher : entry,
              ],
        editingWatcherId: '',
      ),
    );
    unawaited(poll());
    return null;
  }

  Future<void> setAutoStart(AutomodeWatcher watcher, bool value) async {
    await _replaceWatcher(watcher.copyWith(autoStart: value));
    if (value) unawaited(poll());
  }

  Future<void> setEnabled(AutomodeWatcher watcher, bool value) =>
      _replaceWatcher(watcher.copyWith(enabled: value));

  /// Quita la escucha y lo que tenía esperando; lo arrancado queda.
  Future<void> removeWatcher(AutomodeWatcher watcher) async {
    await _repository.deleteWatcher(watcher.id);
    await KeelStore.instance!.delete('desktop_automode_rule_${watcher.id}');
    _rules.remove(watcher.id);
    final dropped = [
      for (final ticket in data.tickets)
        if (ticket.watcherId == watcher.id &&
            ticket.status != AutomodeTicketStatus.started)
          ticket,
    ];
    for (final ticket in dropped) {
      await _repository.deleteTicket(ticket.id);
    }
    updateState(
      data.copyWith(
        watchers: [
          for (final entry in data.watchers)
            if (entry.id != watcher.id) entry,
        ],
        tickets: [
          for (final ticket in data.tickets)
            if (!dropped.contains(ticket)) ticket,
        ],
      ),
    );
  }

  Future<void> _replaceTicket(AutomodeTicket ticket) async {
    await _repository.saveTicket(ticket);
    updateState(
      data.copyWith(
        tickets: [
          for (final entry in data.tickets)
            entry.id == ticket.id ? ticket : entry,
        ],
      ),
    );
  }

  Future<void> _replaceWatcher(AutomodeWatcher watcher) async {
    await _repository.saveWatcher(watcher);
    updateState(
      data.copyWith(
        watchers: [
          for (final entry in data.watchers)
            entry.id == watcher.id ? watcher : entry,
        ],
      ),
    );
  }

  /// La carpeta de trabajo del proyecto de la escucha; vacía si no tiene.
  String _folderOf(AutomodeWatcher watcher) =>
      ProjectsService.instance.notifier.workingDirectoryOf(
        watcher.keelProjectId,
      ) ??
      '';

  String _projectName(String projectId) =>
      ProjectsService.instance.notifier.data.projects
          .where((project) => project.id == projectId)
          .firstOrNull
          ?.name ??
      projectId;

  String _filterLabel(AutomodeWatcher watcher) {
    final states = watcher.states.isEmpty
        ? ''
        : ' · ${watcher.states.join(', ')}';
    final tags = watcher.labels.isEmpty
        ? ''
        : ' · ${watcher.labels.join(watcher.labelsMatchAll ? ' + ' : ' o ')}';
    return switch (watcher.source) {
      TicketSource.linear =>
        'Linear${watcher.linearTeam.isEmpty ? '' : ' · ${watcher.linearTeam}'}$states$tags',
      TicketSource.github => 'GitHub · ${watcher.githubRepo}$tags',
      TicketSource.tasks => 'TASKS/',
    };
  }
}

mixin AutomodeService {
  static final ReactiveNotifier<AutomodeViewModel> instance =
      ReactiveNotifier<AutomodeViewModel>(AutomodeViewModel.new);
}
