import 'dart:async';

import 'package:multiselect_field/multiselect_field.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_core/modules/automode/repository/automode_repository.dart';
import 'package:keel_core/modules/automode/service/automode_request.dart';
import 'package:keel_core/modules/automode/service/ticket_reader.dart';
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

  final _repository = AutomodeRepository();
  final _reader = const TicketReader();
  Timer? _timer;

  @override
  void init() {
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final watchers = await _repository.loadWatchers();
    final tickets = await _repository.loadTickets();
    updateState(data.copyWith(watchers: watchers, tickets: tickets));
    _timer = Timer.periodic(pollEvery, (_) => unawaited(poll()));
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
        waiting: [
          for (final ticket in data.tickets)
            if (ticket.watcherId == watcher.id &&
                ticket.status == AutomodeTicketStatus.waiting)
              ticket,
        ]..sort((a, b) => b.detectedAt.compareTo(a.detectedAt)),
        started:
            ([
                  for (final ticket in data.tickets)
                    if (ticket.watcherId == watcher.id &&
                        ticket.status == AutomodeTicketStatus.started)
                      ticket,
                ]..sort(
                  (a, b) => (b.startedAt ?? b.detectedAt).compareTo(
                    a.startedAt ?? a.detectedAt,
                  ),
                ))
                .take(_recentStarted)
                .toList(),
      ),
  ];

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

  /// Al abrir el alta o cambiar de fuente: trae los proyectos de Linear o
  /// los repos de GitHub que existen, y los labels (en Linear no dependen del
  /// proyecto, así que se traen juntos).
  Future<void> loadSourceOptions(TicketSource source) async {
    updateState(
      data.copyWith(
        loadingOptions: true,
        optionsError: '',
        sourceOptions: const [],
        labelOptions: const [],
      ),
    );
    final sources = switch (source) {
      TicketSource.linear => await _reader.linearProjects(_linearKey),
      TicketSource.github => await _reader.githubRepos(),
    };
    final labels = switch (source) {
      TicketSource.linear => await _reader.linearLabels(_linearKey),
      TicketSource.github => Ok<List<String>, String>(const []),
    };
    updateState(
      data.copyWith(
        loadingOptions: false,
        sourceOptions: sources.when(ok: (names) => names, err: (_) => const []),
        labelOptions: labels.when(ok: (names) => names, err: (_) => const []),
        optionsError: sources.when(ok: (_) => '', err: (message) => message),
      ),
    );
  }

  /// Los labels del repo de GitHub elegido.
  Future<void> loadRepoLabels(String repo) async {
    if (repo.trim().isEmpty) {
      updateState(data.copyWith(labelOptions: const []));
      return;
    }
    final labels = await _reader.githubLabels(repo);
    updateState(
      data.copyWith(
        labelOptions: labels.when(ok: (names) => names, err: (_) => const []),
      ),
    );
  }

  /// Lo que ofrece el selector de proyecto o repo, con búsqueda.
  List<Choice<String>> get sourceChoices => [
    for (final name in data.sourceOptions) Choice(name, name, metadata: name),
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
      } else if (known.status == AutomodeTicketStatus.waiting) {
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
            ticket.status == AutomodeTicketStatus.waiting &&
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

  /// «Iniciar trabajo»: una conversación nueva de Keel AI con el pedido de
  /// resolver el ticket. Con [openConversation] la columna la muestra; el
  /// arranque automático no le roba la vista a nadie.
  Future<void> start(
    AutomodeTicket ticket, {
    bool openConversation = true,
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

  /// Agrega una escucha desde el formulario.
  /// Devuelve el motivo si falta algo, o null si se agregó.
  Future<String?> addWatcher({
    required TicketSource source,
    required String keelProjectId,
    required String linearProject,
    required String githubRepo,
    required List<String> labels,
    required bool autoStart,
  }) async {
    if (keelProjectId.isEmpty) return 'project';
    if (source == TicketSource.github && githubRepo.trim().isEmpty) {
      return 'repo';
    }
    final watcher = AutomodeWatcher(
      id: generateUuidV4(),
      source: source,
      keelProjectId: keelProjectId,
      linearProject: linearProject.trim(),
      githubRepo: githubRepo.trim(),
      labels: labels,
      autoStart: autoStart,
    );
    await _repository.saveWatcher(watcher);
    updateState(data.copyWith(watchers: [...data.watchers, watcher]));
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
    final tags = watcher.labels.isEmpty
        ? ''
        : ' · ${watcher.labels.join(', ')}';
    return switch (watcher.source) {
      TicketSource.linear =>
        'Linear${watcher.linearProject.isEmpty ? '' : ' · ${watcher.linearProject}'}$tags',
      TicketSource.github => 'GitHub · ${watcher.githubRepo}$tags',
    };
  }
}

mixin AutomodeService {
  static final ReactiveNotifier<AutomodeViewModel> instance =
      ReactiveNotifier<AutomodeViewModel>(AutomodeViewModel.new);
}
