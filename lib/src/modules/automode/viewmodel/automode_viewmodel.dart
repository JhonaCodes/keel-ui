import 'dart:async';

import 'package:multiselect_field/multiselect_field.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_core/modules/automode/repository/automode_repository.dart';
import 'package:keel_core/modules/automode/service/automode_request.dart';
import 'package:keel_core/modules/automode/service/ticket_reader.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/shared/shared.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/automode/model/automode_state.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';

/// El automode: escucha tickets de Linear e issues de GitHub asignados al
/// dueño, los deja en una lista esperando «Iniciar trabajo» y, al arrancar
/// uno, abre una conversación de Keel AI con el pedido de resolverlo; Keel AI
/// lanza la sesión en el proyecto hasta dejar el PR en draft.
///
/// Solo lee los tickets. Revisa cada [pollEvery] mientras la app está abierta.
class AutomodeViewModel extends ViewModel<AutomodeState> {
  AutomodeViewModel() : super(const AutomodeState());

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
  final _reader = const TicketReader();
  Timer? _timer;
  Timer? _pumpTimer;

  @override
  void init() {
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pumpTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final watchers = await _repository.loadWatchers();
    final tickets = await _repository.loadTickets();
    final maxParallel = await _repository.loadMaxParallel();
    updateState(
      data.copyWith(
        watchers: watchers,
        tickets: tickets,
        maxParallel: maxParallel,
      ),
    );
    _timer = Timer.periodic(pollEvery, (_) => unawaited(poll()));
    _pumpTimer = Timer.periodic(_pumpEvery, (_) => unawaited(_pump()));
    await poll();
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
        filterLabel: _filterLabel(watcher),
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
        started:
            ([
                  for (final ticket in _ticketsOf(
                    watcher,
                    AutomodeTicketStatus.started,
                  ))
                    if (!isWorking(ticket)) ticket,
                ]..sort(
                  (a, b) => (b.startedAt ?? b.detectedAt).compareTo(
                    a.startedAt ?? a.detectedAt,
                  ),
                ))
                .take(_recentStarted)
                .toList(),
      ),
  ];

  List<AutomodeTicket> _ticketsOf(
    AutomodeWatcher watcher,
    AutomodeTicketStatus status,
  ) => [
    for (final ticket in data.tickets)
      if (ticket.watcherId == watcher.id && ticket.status == status) ticket,
  ];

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
              session.request.contains(ticket.key) &&
              (startedAt == null || !session.createdAt.isBefore(startedAt)),
        ) ??
        false;
  }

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
      TicketSource.linear => await _reader.linearTeams(_linearKey),
      TicketSource.github => await _reader.githubRepos(),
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
      TicketSource.linear => await _reader.linearStates(_linearKey, name),
      TicketSource.github => Ok<List<String>, String>(const []),
    };
    final labels = switch (source) {
      TicketSource.linear => await _reader.linearLabels(_linearKey, name),
      TicketSource.github => await _reader.githubLabels(name),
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
  Future<void> poll() async {
    if (data.polling) return;
    updateState(data.copyWith(polling: true));
    final errors = <String, String>{};
    final apiKey = _linearKey;
    for (final watcher in data.watchers.where((entry) => entry.enabled)) {
      final result = await _reader.read(watcher, linearApiKey: apiKey);
      await result.when(
        ok: (fetched) => _merge(watcher, fetched),
        err: (message) async => errors[watcher.id] = message,
      );
    }
    updateState(
      data.copyWith(polling: false, errors: errors, lastPollAt: DateTime.now()),
    );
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

  Future<void> _launch(
    AutomodeTicket ticket, {
    required bool openConversation,
  }) async {
    final watcher = data.watchers
        .where((entry) => entry.id == ticket.watcherId)
        .firstOrNull;
    if (watcher == null) return;
    final agents = AgentsService.instance.notifier;
    await agents.ready;
    final agentId = agents.startNewKeelAiSession();
    if (agentId == null) return;
    final started = ticket.copyWith(
      status: AutomodeTicketStatus.started,
      keelAiAgentId: agentId,
      startedAt: DateTime.now(),
    );
    await _replaceTicket(started);
    unawaited(
      agents.sendMessage(
        agentId,
        ticket.toKeelAiRequest(
          projectName: _projectName(watcher.keelProjectId),
        ),
      ),
    );
    if (openConversation) openTicketConversation(started);
  }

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
    };
  }
}

mixin AutomodeService {
  static final ReactiveNotifier<AutomodeViewModel> instance =
      ReactiveNotifier<AutomodeViewModel>(AutomodeViewModel.new);
}
