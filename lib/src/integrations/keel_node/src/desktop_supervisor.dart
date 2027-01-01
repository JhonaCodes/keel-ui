part of '../keel_node.dart';

typedef SupervisorMap = Map<String, dynamic>;

/// A single run. Only owned session ids can receive decisions or cancellation.
class DesktopSupervisor extends ChangeNotifier {
  static final instance = DesktopSupervisor();
  SupervisorFleet? _fleet;
  String? _localId, _claiming;
  bool _resuming = false;
  String label = '';
  bool autonomous = true, wasCancelled = false, endedByTime = false;
  int tokenBudget = 0;
  DateTime? ended;
  final events = <SupervisorMap>[];
  final _answering = <String>{};
  final _consulting = <String>{};
  final _advisers = <Process>{};
  void _cancelAdvisers() {
    for (final proc in _advisers) {
      proc.kill();
    }
    _advisers.clear();
  }

  int _adviceTokens = 0;
  final _observed = <String, String>{};
  Future<void> _writes = Future.value();
  void _changed() => notifyListeners();
  KeelApiClient? _client;
  NodeLinkHost? _host;
  Timer? _poll, _deadline;
  bool _busy = false, offline = false;
  SupervisorMap? _window;
  String? _stopping;
  final _owned = <String, String>{};
  List<SidebarGroupSlot> groups = const [];
  List<SupervisorGoal> objectives = [];
  final _checks = <String, DateTime>{};
  final _attempts = <String, int>{};
  final notes = <String, String>{};
  int parallel = 3;
  bool paused = false;
  bool autoResume = true, recover = true, report = true;
  bool get expired => _expired;
  String? _lastSaved;
  Future<void> configure({
    bool? credits,
    bool? restart,
    bool? summary,
    bool? auto,
    int? budget,
  }) async {
    if (budget != null && budget < 0) {
      throw ArgumentError('Presupuesto negativo.');
    }
    autonomous = auto ?? autonomous;
    if (!autonomous) _cancelAdvisers();
    tokenBudget = budget ?? tokenBudget;
    if (id != null) {
      _record('configured', detail: 'YOLO · $autonomous · $tokenBudget tokens');
    }
    autoResume = credits ?? autoResume;
    recover = restart ?? recover;
    report = summary ?? report;
    notifyListeners();
    await _save();
  }

  DateTime? started;
  final _pausedIds = <String>{};
  String? finalReport;
  Session? sessionFor(SupervisorMap j) => projects
      .where((p) => p.id == j['project'])
      .firstOrNull
      ?.sessions
      .where((s) => s.id == j['session'])
      .firstOrNull;
  // Distinct git worktrees have distinct roots even with a shared .git dir.
  static String checkout(String path) {
    try {
      final root = Directory(path).resolveSymbolicLinksSync();
      var dir = Directory(root);
      while (dir.parent.path != dir.path) {
        if (FileSystemEntity.typeSync(p.join(dir.path, '.git')) !=
            FileSystemEntityType.notFound) {
          return dir.path;
        }
        dir = dir.parent;
      }
      return root;
    } on FileSystemException {
      return p.normalize(p.absolute(path));
    }
  }

  bool hasSlot(String projectId) {
    final fleet = _fleet;
    if (fleet != null) {
      if (!fleet.ready || fleet.used >= fleet.capacity || overBudget) {
        return false;
      }
      if (occupied >= parallel) return false;
      if (isolated(projectId)) return true;
    }
    final running = jobs
        .where((j) => !terminal(j['phase']) && j['phase'] != 'queued')
        .toList();
    if (running.length >= parallel.clamp(1, 3)) return false;
    final all = projects;
    final target = all.where((p) => p.id == projectId).firstOrNull;
    if (target == null) {
      return true; // claim and report missing target as failed
    }
    final root = checkout(target.workingDirectory);
    if (fleet != null) {
      for (final other in fleet.active) {
        for (final j in other.jobs) {
          if (terminal(j['phase']) ||
              (j['phase'] == 'queued' && other._claiming != j['project'])) {
            continue;
          }
          final p = all.where((p) => p.id == j['project']).firstOrNull;
          if (p != null && checkout(p.workingDirectory) == root) return false;
        }
      }
    }
    return !all.any(
      (p) =>
          (p.sessions.any((s) => s.isRunning) ||
              running.any((j) => j['project'] == p.id)) &&
          checkout(p.workingDirectory) == root,
    );
  }

  void boundRetries(String sid) {
    if (until != null) ProjectsStore.instance.limitCreditRetries(sid, until!);
  }

  Future<void> launch(
    DateTime end,
    List<SupervisorGoal> list,
    int limit,
  ) async {
    if (active || !linked || busy || !end.isAfter(DateTime.now())) return;
    notes.clear();
    parallel = limit.clamp(1, 3);
    objectives = List.of(list);
    paused = false;
    _pausedIds.clear();
    started = DateTime.now();
    finalReport = null;
    await _start(end, {
      for (final o in list)
        for (final project in o.repos) project: o.text,
    });
  }

  void pauseSession(String project, String sid) =>
      ProjectsStore.instance.stopSession(project, sid);
  Future<void> pauseRun() async {
    if (!active || paused || _expired) return;
    paused = true;
    _cancelAdvisers();
    _record('paused');
    for (final job in jobs) {
      final sid = _owned[job['project']];
      final s = sessionFor(job);
      if (sid != null &&
          s != null &&
          s.id == sid &&
          s.isRunning &&
          s.pendingPermission == null &&
          s.pendingDecisions.isEmpty) {
        _pausedIds.add(sid);
        pauseSession(job['project'], sid);
      }
    }
    notifyListeners();
    await _save();
    await refresh();
  }

  Future<void> resumeRun() async {
    if (!paused || !active || busy || _expired || stopping || overBudget) {
      return;
    }
    if (_fleet != null && _fleet!.used + _pausedIds.length > _fleet!.capacity) {
      throw StateError('Sin cupos disponibles para reanudar.');
    }
    _busy = true;
    _resuming = true;
    try {
      await _request();
      if (!active || _expired || stopping) return;
      for (final job in jobs) {
        final sid = job['session'];
        if (_expired || stopping || !linked) return;
        if (!_pausedIds.contains(sid) || _owned[job['project']] != sid) {
          continue;
        }
        final s = sessionFor(job);
        if (s == null || s.isRunning) continue;
        final step = s.messages.lastOrNull?.workNodeId;
        final (ok, _, _) = await _host!.run(
          KeelCommand.create(
            nodeId: _client!.nodeId,
            type: step == null
                ? KeelCommandType.sessionMessage
                : KeelCommandType.sessionRetryStep,
            payload: {
              'sessionId': sid,
              'stepId': ?step,
              if (step == null)
                'text':
                    'Retoma el plan interrumpido sin repetir trabajo verificado. Objetivo: ${job["goal"]}. Corte: $until.',
            },
          ),
        );
        if (stopping || wasCancelled || !linked) {
          cancelSession(job['project'], sid);
          return;
        }
        if (ok) _pausedIds.remove(sid);
      }
      paused = _pausedIds.isNotEmpty;
      if (!paused) _record('resumed');
      await _save();
    } catch (_) {
      offline = true;
    } finally {
      _resuming = false;
      _busy = false;
      notifyListeners();
    }
    if (!paused) await refresh();
  }

  String progress(SupervisorMap job) {
    final session = projects
        .where((p) => p.id == job['project'])
        .firstOrNull
        ?.sessions
        .where((s) => s.id == job['session'])
        .firstOrNull;
    final decision = session?.pendingDecisions.firstOrNull;
    if (decision != null && !terminal(job['phase'])) {
      return ApiText.visible('${decision.title} · ${decision.detail}', 450);
    }
    if (notes.containsKey(job['project'])) return notes[job['project']]!;
    if (session == null) return job['goal'];
    final plan = session.plan.where((item) => !item.discarded);
    final pending = plan.where((item) => item.pending).firstOrNull;
    final count = plan.isEmpty
        ? ''
        : '${plan.where((i) => i.done).length}/${plan.length} · ';
    final last = session.messages
        .where((m) => m.role.name != 'user' && m.text.trim().isNotEmpty)
        .lastOrNull;
    final detail = terminal(job['phase'])
        ? last?.text
        : pending?.text ?? last?.text;
    return count + (detail ?? (job['goal'] as String));
  }

  bool get linked => _client != null;
  bool get busy => _busy;
  List<Project> get projects => ProjectsStore.instance.data.projects
      .where((p) => p.workingDirectory.isNotEmpty)
      .toList();
  List<SupervisorMap> get jobs =>
      (_window?['jobs'] as List? ?? []).cast<SupervisorMap>();
  String? get id => _window?['id'] as String?;
  DateTime? get until => _window == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch((_window!['until'] as int) * 1000);
  static bool terminal(String phase) =>
      const {'stopped', 'finished', 'failed'}.contains(phase);
  bool get active => jobs.any((j) => !terminal(j['phase']));
  bool get stopping => _stopping != null;
  bool get _expired => until != null && !DateTime.now().isBefore(until!);
  String get _key => _localId != null
      ? '${_fleet!._prefix}$_localId'
      : 'supervisor_v1_${_client!.nodeId}';

  void attach(KeelApiClient api, NodeLinkHost host) {
    _client = api;
    _host = host;
    _poll?.cancel();
    _poll = Timer.periodic(
      const Duration(seconds: 10),
      (_) => unawaited(refresh()),
    );
    unawaited(refresh(restore: true));
  }

  void detach(KeelApiClient api) {
    if (!identical(_client, api)) return;
    _poll?.cancel();
    _deadline?.cancel();
    // Closing the application releases the link. Only a stop cancels workers.
    _client = null;
    _fleet = null;
    _attempts.clear();
    _checks.clear();
    _observed.clear();
    _answering.clear();
    _cancelAdvisers();
    _consulting.clear();
    _adviceTokens = 0;
    events.clear();
    wasCancelled = false;
    endedByTime = false;
    ended = null;
    label = '';
    tokenBudget = 0;
    autonomous = true;
    _host = null;
    notes.clear();
    objectives = [];
    _pausedIds.clear();
    paused = false;
    started = null;
    finalReport = null;
    _lastSaved = null;
    autoResume = true;
    recover = true;
    report = true;
    groups = const [];
    _window = null;
    _owned.clear();
    _stopping = null;
    notifyListeners();
  }

  void cancelSession(String project, String sid) => ProjectsStore.instance
      .abandonSession(project, sid, 'Supervisor · jornada detenida');

  Future<void> validateWorker(Project project, Session session) async {
    await SupervisedCheckout.forSession(project, session.id);
    if (!ProjectsStore.instance
        .choosableWorkflowsOf(project)
        .any((flow) => flow.id == session.workflowId)) {
      throw StateError('Workflow unavailable');
    }
  }

  Future<List<SupervisorMap>> loadQueue(Project project, Map spec) =>
      SupervisorQueue.load(project, spec);
  Future<bool?> itemClosed(Project project, Map item) =>
      SupervisorQueue.closed(project, item);
  Future<bool> closeItem(Project project, Map item) =>
      SupervisorQueue.close(project, item);
  void askSession(String project, String sid, String text) =>
      unawaited(ProjectsStore.instance.replyInSession(project, sid, text));

  Future<String?> retryStep(String project, String sid, String step) =>
      ProjectsStore.instance.retryWorkNode(project, sid, step);
  void _cancelOwned() {
    for (final entry in _owned.entries) {
      final project = projects.where((p) => p.id == entry.key).firstOrNull;
      final session = project?.sessions
          .where((s) => s.id == entry.value)
          .firstOrNull;
      if (session != null && session.status == SessionStatus.running) {
        cancelSession(entry.key, entry.value);
      }
    }
    for (final job in jobs) {
      for (final item in SupervisorQueue.of(job)) {
        if (item['state'] != 'parked') continue;
        final s = _sessionOf(job['project'], item['session']);
        if (s?.status == SessionStatus.running) {
          cancelSession(job['project'], s!.id);
        }
      }
    }
  }

  void _arm() {
    _deadline?.cancel();
    if (!active || until == null || _expired) return;
    _deadline = Timer(until!.difference(DateTime.now()), () {
      unawaited(refresh());
    });
  }

  SupervisorMap _snapshot() => {
    'node': _client!.nodeId,
    'label': label,
    'events': events,
    'autonomous': autonomous,
    'budget': tokenBudget,
    'adviceTokens': _adviceTokens,
    'cancelled': wasCancelled,
    'cutoff': endedByTime,
    'ended': ended?.toIso8601String(),
    'autoResume': autoResume,
    'recover': recover,
    'summary': report,
    'window': _window,
    'objectives': [for (final o in objectives) o.toJson()],
    'parallel': parallel,
    'paused': paused,
    'pausedIds': _pausedIds.toList(),
    'started': started?.toIso8601String(),
    'report': finalReport,
    'attempts': Map.of(_attempts),
    'notes': Map.of(notes),
    'owned': Map.of(_owned),
    'stopping': _stopping,
  };

  void _restore(SupervisorMap saved) {
    label = saved['label'] ?? '';
    events.addAll(List<SupervisorMap>.from(saved['events'] ?? []));
    autonomous = saved['autonomous'] ?? true;
    _adviceTokens = saved['adviceTokens'] ?? 0;
    tokenBudget = saved['budget'] ?? 0;
    wasCancelled = saved['cancelled'] ?? false;
    endedByTime = saved['cutoff'] ?? false;
    ended = DateTime.tryParse(saved['ended'] ?? '');
    _window = saved['window'] as SupervisorMap?;
    objectives = [
      for (final o in saved['objectives'] ?? []) SupervisorGoal.read(o),
    ];
    parallel = (saved['parallel'] as int? ?? 3).clamp(1, 3);
    autoResume = saved['autoResume'] ?? true;
    recover = saved['recover'] ?? true;
    report = saved['summary'] ?? true;
    paused = saved['paused'] ?? false;
    _pausedIds.addAll(List<String>.from(saved['pausedIds'] ?? []));
    started = DateTime.tryParse(saved['started'] ?? '');
    finalReport = saved['report'];
    _attempts.addAll(Map<String, int>.from(saved["attempts"] ?? {}));
    notes.addAll(Map<String, String>.from(saved["notes"] ?? {}));
    _owned.addAll(Map<String, String>.from(saved['owned'] ?? {}));
    _stopping = saved['stopping'] as String?;
    if (!recover && active && !stopping) {
      paused = true;
      for (final j in jobs) {
        final session = sessionFor(j);
        if (session != null &&
            !session.isRunning &&
            session.pendingDecisions.isEmpty &&
            _owned[j['project']] == session.id) {
          _pausedIds.add(session.id);
        }
      }
    }
    for (final sid in _owned.values) {
      boundRetries(sid);
    }
    if (stopping && !_expired) _cancelOwned();
    _arm();
    for (final j in jobs) {
      _observed[j['project']] = j['phase'];
    }
  }

  Future<void> _save() async {
    if (!linked || (_window == null && _owned.isEmpty)) return;
    final key = _key;
    final encoded = jsonEncode(_snapshot());
    final pending = _writes.then((_) async {
      if (_lastSaved == encoded) return;
      await KeelStore.instance!.put(key, jsonDecode(encoded));
      _lastSaved = encoded;
    });
    _writes = pending.catchError((_) {});
    await pending;
  }

  Future<void> _request([SupervisorMap? body]) async {
    final api = _client!;
    if (_localId != null) {
      _transition(body);
    } else {
      final answer = await api
          .call(
            'supervisor',
            body == null ? 'GET' : 'POST',
            'nodes/supervisor',
            body,
          )
          .timeout(const Duration(seconds: 12));
      if (!identical(api, _client) || answer.status != 200) {
        throw StateError('Supervisor unavailable');
      }
      final next = jsonDecode(answer.text) as SupervisorMap?;
      if (next?['id'] != id) {
        if (id != null && active && _fleet != null) {
          if (!_expired) _cancelOwned();
          for (final job in jobs) {
            if (!terminal(job['phase'])) job['phase'] = 'stopped';
          }
          endedByTime = _expired;
          _record(endedByTime ? 'cutoff' : 'cancelled');
          ended = DateTime.now();
          _owned.clear();
        }
        await _fleet?.archiveLegacy();
        if (!identical(api, _client)) return;
        if (id != null) {
          _adviceTokens = 0;
          tokenBudget = 0;
          autonomous = true;
          label = '';
          paused = false;
          _pausedIds.clear();
          events.clear();
          _observed.clear();
          ended = null;
          endedByTime = wasCancelled = false;
          finalReport = null;
          started = DateTime.now();
        }
        if (body?['action'] != 'start') {
          objectives = [];
          notes.clear();
          _attempts.clear();
        }
        if (!_expired) _cancelOwned();
        _owned.clear();
        _stopping = null;
      }
      if (next == null && _window == null) return;
      if (next == null && _fleet != null) {
        await KeelStore.instance!.delete(_key);
        if (!identical(api, _client)) return;
        _lastSaved = null;
      }
      _window = next;
    }
    if (_expired && !wasCancelled && ended == null && !endedByTime) {
      endedByTime = true;
      _record('cutoff');
    }
    if (!_expired &&
        _localId == null &&
        jobs.any((j) => j['phase'] == 'stopped')) {
      _cancelOwned();
    }
    for (final j in jobs) {
      if (_owned[j['project']] != null &&
          _owned[j['project']] == j['session']) {
        final decisions = sessionFor(j)?.decisions ?? const <SessionDecision>[];
        final seen = events
            .where((e) => e['project'] == j['project'])
            .map((e) => (e['decision'], e['event']))
            .toSet();
        for (final d in decisions) {
          final event = switch (d.status) {
            SessionDecisionStatus.pending => 'decision',
            SessionDecisionStatus.answered => 'answered',
            SessionDecisionStatus.granted => 'approved',
            SessionDecisionStatus.denied => 'denied',
            SessionDecisionStatus.cancelled => 'stopped',
          };
          if (seen.contains((d.id, event)) ||
              (event == 'answered' && seen.contains((d.id, 'reopened')))) {
            continue;
          }
          _record(
            event,
            project: j['project'],
            decision: d.id,
            at: d.resolvedAt ?? d.createdAt,
            detail: ApiText.visible(d.title, 175),
          );
        }
      }
      if (_observed[j['project']] != j['phase']) {
        _record(j['phase'], project: j['project']);
        _observed[j['project']] = j['phase'];
      }
    }
    for (final j in jobs.where((j) => terminal(j['phase']))) {
      _owned.remove(j['project']);
    }
    if (!active && jobs.isNotEmpty) {
      ended ??= DateTime.now();
      paused = false;
      _pausedIds.clear();
      if (report) {
        finalReport ??= jobs
            .map((j) {
              final project = projects
                  .where((p) => p.id == j['project'])
                  .firstOrNull;
              return '${project?.name ?? j["project"]} · ${j["phase"]}\n${SupervisorQueue.of(j).isEmpty ? '${j["goal"]}\n${progress(j)}' : SupervisorQueue.summary(j)}';
            })
            .join('\n\n');
      }
    }
    _arm();
    await _save();
    notifyListeners();
  }

  Future<void> start(DateTime end, Map<String, String> goals) => launch(end, [
    for (final g in goals.entries)
      SupervisorGoal(g.key, g.value, [g.key], const [], false, const {}),
  ], 3);
  Future<void> _start(DateTime end, Map<String, String> goals) => refresh(
    startBody: {
      'action': 'start',
      'until': end.millisecondsSinceEpoch ~/ 1000,
      'targets': [
        for (final entry in goals.entries)
          {'project': entry.key, 'goal': entry.value.trim()},
      ],
    },
  );
  Future<void> stop() async {
    if (!active || stopping || !linked) return;
    _stopping = id;
    wasCancelled = true;
    _cancelAdvisers();
    _record('cancelled');
    _cancelOwned();
    notifyListeners();
    await _save();
    if (_localId != null) {
      await _request({'action': 'stop', 'id': id});
      _stopping = null;
      await _save();
      notifyListeners();
    } else {
      await refresh();
    }
  }

  Future<void> refresh({bool restore = false, SupervisorMap? startBody}) async {
    if (_busy || !linked) return;
    _busy = true;
    notifyListeners();
    try {
      if (restore) {
        final saved = await KeelStore.instance!.get(_key);
        if (!linked) return;
        if (saved != null) {
          _restore(saved);
        }
      }

      if (restore) {
        final layout = await KeelStore.instance!.get('sidebar_layout_project');
        if (layout != null) {
          groups = SidebarLayout.fromJson(
            layout,
          ).slots.whereType<SidebarGroupSlot>().toList();
        }
      }
      await _request(startBody);
      if (stopping && active) {
        await _request({'action': 'stop', 'id': id});
      }
      if (!active && stopping) {
        _stopping = null;
        await _save();
      }
      offline = false;
      for (final job in jobs.toList()) {
        if (!linked || _expired || stopping) break;
        if (!terminal(job['phase'])) await _advance(job);
      }
    } catch (_) {
      offline = true;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String?> startWorkflow(
    String project,
    String workflow,
    String delivery,
    String prompt,
    bool Function() allowed,
  ) => ProjectsStore.instance.startSupervised(
    project,
    workflow,
    delivery,
    prompt,
    allowed,
  );

  Future<void> _advance(SupervisorMap job) async {
    final projectId = job['project'] as String;
    final project = projects.where((p) => p.id == projectId).firstOrNull;
    final key = {'id': id, 'project': projectId};
    if (paused && _localId != null && _owned[projectId] == null) return;
    if (job['phase'] == 'queued') {
      if (paused) return;
      final after = DateTime.tryParse(job['after'] ?? '');
      if (after != null && after.isAfter(DateTime.now())) return;
      if (!hasSlot(projectId) || _expired || overBudget) return;
      if (_localId != null && _takeNext(job)) {
        _record('resumed', project: projectId);
        await _save();
        return;
      }
      final objective = objectives
          .where((o) => o.repos.contains(projectId))
          .firstOrNull;
      final item = SupervisorQueue.current(job);
      final goal =
          (objective?.prompt(projectId) ?? job['goal'] as String) +
          (item == null
              ? ''
              : SupervisorQueue.prompt(job, item, objective!.delivery));
      _claiming = projectId;
      try {
        await _request({...key, 'action': 'claim'});
      } finally {
        _claiming = null;
      }
      if (paused && _localId != null && !wasCancelled) {
        job['phase'] = 'queued';
        await _save();
        return;
      }
      if (_expired ||
          stopping ||
          !linked ||
          paused ||
          wasCancelled ||
          key['id'] != id) {
        return;
      }
      if (project != null &&
          projects
                  .where(
                    (p) => p.name.toLowerCase() == project.name.toLowerCase(),
                  )
                  .length ==
              1 &&
          (isolated(projectId) || !project.sessions.any((s) => s.isRunning))) {
        String? sid;
        if (objective != null && objective.workflows.containsKey(projectId)) {
          try {
            sid = await startWorkflow(
              projectId,
              objective.workflows[projectId]!,
              objective.delivery,
              '$goal\nSupervisor: ejecuta el workflow punto por punto, primero problemas complejos y contratos API, UI al final. Coordina dependencias con las otras sesiones sin modificar sus repositorios. Corrige hallazgos y repite pruebas y auditoría. Solo trabaja en tu worktree. Termina con PR y su URL. ${SupervisorPolicy.research} ${objective.delivery == "merge" ? "Automerge autorizado tras pruebas y revisiones aprobadas, sin saltar protecciones." : "Deja el PR en borrador."} Sin despliegue. No empieces unidades nuevas desde $until.',
              () =>
                  linked &&
                  !stopping &&
                  !wasCancelled &&
                  !paused &&
                  !_expired &&
                  id == key['id'],
            );
          } catch (e) {
            notes[projectId] =
                'No se inició el workflow en worktree: ${e is StateError ? e.message : e.runtimeType}';
          }
        } else {
          final (ok, _, data) = await _host!.run(
            KeelCommand.create(
              nodeId: _client!.nodeId,
              type: KeelCommandType.sessionStart,
              payload: {
                'project': project.name,
                'prompt':
                    '$goal\n\nSupervisor · ${project.name}. ${autonomous ? 'Modo YOLO local. Resuelve los problemas técnicos sin preguntar.' : 'Consulta las decisiones pendientes con la persona.'} Si una auditoría falla, devuelve los hallazgos al implementador y vuelve a verificar. Ante una decisión de negocio faltante, registra el bloqueo y sigue con el resto aprobado. Trabaja solo en este proyecto y con las decisiones aprobadas. Verifica los cambios y deja un resumen con evidencias y pendientes. ${SupervisorPolicy.research} No publiques ni despliegues. No inicies trabajo nuevo desde $until. Termina lo que ya esté en curso.',
              },
            ),
          );
          if (!ok) {
            notes[projectId] =
                'Keel no pudo abrir la sesión en el proyecto asignado.';
          }
          if (ok && data['sessionId'] is String) {
            sid = data['sessionId'] as String;
          }
        }
        if (paused && sid == null && _localId != null && !wasCancelled) {
          job['phase'] = 'queued';
          await _save();
          return;
        }
        if (sid != null) {
          if (!linked || stopping || wasCancelled || id != key['id']) {
            cancelSession(projectId, sid);
            return;
          }
          boundRetries(sid);
          _owned[projectId] = sid;
          if (paused) {
            _pausedIds.add(sid);
            pauseSession(projectId, sid);
          }
          final claimed = jobs
              .where((j) => j['project'] == projectId)
              .firstOrNull;
          if (_localId != null && claimed != null) claimed['session'] = sid;
          await _save();
        }
      }
    }
    // A server snapshot alone must never authorize control of an unrelated local session.
    final sid = _owned[projectId];
    if (_localId != null &&
        !paused &&
        sid == null &&
        job['phase'] == 'starting' &&
        !wasCancelled) {
      notes.putIfAbsent(
        projectId,
        () =>
            'No se confirmó una sesión para este proyecto. Revisa el equipo y el workflow antes de volver a intentarlo.',
      );
    }
    if (job['session'] != null && job['session'] != sid) return;
    final session = projects
        .where((p) => p.id == projectId)
        .firstOrNull
        ?.sessions
        .where((s) => s.id == sid)
        .firstOrNull;
    if (session != null &&
        autonomous &&
        !overBudget &&
        !wasCancelled &&
        !paused &&
        !stopping &&
        linked &&
        !_expired &&
        id == key['id'] &&
        !_pausedIds.contains(sid) &&
        _owned[projectId] == session.id) {
      if (project != null && needsCheckoutRetry(session)) {
        // A workflow report asking to refresh the checkout is not a live
        // tool permission. Retry the step once, with no grant, after checking
        // the registered worktree and its existing workspace policy.
        try {
          final scoped = await SupervisedCheckout.forSession(
            project,
            session.id,
          );
          final gate = await ProjectsStore.workspaceGate?.call(
            scoped,
            session.id,
            'Bash',
            'git status',
          );
          if (gate != null &&
              gate.blocked == null &&
              !gate.review &&
              linked &&
              !paused &&
              !stopping &&
              !_expired &&
              id == key['id'] &&
              _owned[projectId] == session.id) {
            unawaited(
              resolve(
                projectId,
                session,
                session.pendingDecisions.first.id,
                checkoutRetry,
                null,
                null,
              ),
            );
            return;
          }
        } catch (_) {
          // Keep the decision pending if the checkout cannot be validated.
        }
      }
      final reply = await decide(project!, session);
      if (!_canAct(projectId, session.id) || !autonomous) return;
      if (reply != null) {
        // Resolving a decision can run a whole turn. Keep other jobs polling.
        unawaited(
          resolve(
            projectId,
            session,
            session.pendingDecisions.first.id,
            reply.answer,
            reply.approve,
            reply.reopen,
          ),
        );
        return;
      }
    }
    if (_fleet != null &&
        session != null &&
        session.status == SessionStatus.failed &&
        autonomous &&
        _canAct(projectId, session.id) &&
        !_pausedIds.contains(sid) &&
        (await _resumeLegacyStep(project!, session) ||
            await _retryBlocked(projectId, session))) {
      return;
    }
    if (session != null && _canAct(projectId, session.id)) {
      if (await _park(job, session)) return;
      if (session.status == SessionStatus.running &&
          SupervisorQueueRun.stuck(session)) {
        final issue =
            'Sin avance: la recuperación automática se repite. ${session.messages.reversed.where((m) => m.role.name == 'error').firstOrNull?.text ?? ''}';
        if (notes[projectId] != ApiText.visible(issue, 300)) {
          notes[projectId] = ApiText.visible(issue, 300);
          _record('stuck', project: projectId, detail: notes[projectId]);
        }
        // Alone, it keeps retrying and asks for attention. In a queue it
        // yields: the worktree stays and the next task goes on.
        if (SupervisorQueue.current(job) != null) {
          cancelSession(projectId, session.id);
          await _save();
          return;
        }
      }
    }
    var phase = _pausedIds.contains(sid)
        ? 'waiting'
        : session == null
        ? 'failed'
        : phaseOf(session);
    if (phase == 'finished' &&
        session != null &&
        session.supervisedDelivery.isNotEmpty &&
        project != null &&
        !paused &&
        !stopping &&
        !_expired &&
        !wasCancelled) {
      phase = await _reviewDelivery(project, session);
      if (id != key['id'] || !linked || paused || stopping || _expired) return;
      await _save();
    }
    if (_localId != null &&
        SupervisorQueue.current(job) != null &&
        DesktopSupervisor.terminal(phase) &&
        !paused &&
        !stopping &&
        !wasCancelled &&
        !_expired) {
      phase = await _settle(job, project, session, phase);
      if (phase == 'queued' || id != key['id'] || !linked) return;
    }
    if (phase == 'credits' && !autoResume && !paused) {
      await pauseRun();
      return;
    }
    if (phase != job['phase'] &&
        !stopping &&
        !wasCancelled &&
        !_expired &&
        linked &&
        key['id'] == id) {
      await _request({
        ...key,
        'action': 'report',
        'phase': phase,
        'session': sid,
      });
    }
  }

  static String? deliveryIssue(Map pr, String branch, String head, bool merge) {
    if (pr['headRefName'] != branch ||
        pr['headRefOid'] != head ||
        pr['isCrossRepository'] != false ||
        pr['state'] == 'CLOSED' ||
        !RegExp(
          r'^https://[^/]+/[^/]+/[^/]+/pull/[0-9]+$',
        ).hasMatch(pr['url'] ?? '')) {
      return 'Falta PR de la rama y revisión actuales';
    }
    if (pr['state'] == 'MERGED') return null;
    if (pr['state'] != 'OPEN') return 'PR no disponible';
    if (!merge) return null;
    if (pr['reviewDecision'] == 'CHANGES_REQUESTED' ||
        pr['mergeStateStatus'] == 'DIRTY') {
      return 'Resuelve revisiones o conflictos';
    }
    if (pr['isDraft'] == true) return 'PR en borrador';
    if (pr['autoMergeRequest'] != null) return 'Automerge en espera';
    return 'Falta completar automerge';
  }

  Future<String> _reviewDelivery(Project project, Session s) async {
    final run = id;
    final now = DateTime.now();
    if (_checks[s.id]?.isAfter(now) ?? false) return 'waiting';
    _checks[s.id] = now.add(const Duration(minutes: 1));
    bool allowed() =>
        run == id &&
        !wasCancelled &&
        linked &&
        !paused &&
        !stopping &&
        !_expired &&
        _owned[project.id] == s.id;
    try {
      final checkout = SupervisedCheckout(project.workingDirectory, s.id);
      final cwd = await checkout.open();
      final head = await checkout.git(cwd, ['rev-parse', 'HEAD']);
      final gh = File('/opt/homebrew/bin/gh').existsSync()
          ? '/opt/homebrew/bin/gh'
          : 'gh';
      final result = await Process.run(
        gh,
        [
          'pr',
          'list',
          '--head',
          checkout.branch,
          '--state',
          'all',
          '--json',
          'url,state,headRefName,headRefOid,isCrossRepository,isDraft,reviewDecision,mergeStateStatus,autoMergeRequest',
        ],
        workingDirectory: cwd,
        environment: {'GH_PROMPT_DISABLED': '1'},
      ).timeout(const Duration(seconds: 15));
      if (result.exitCode != 0) throw StateError('gh');
      final list = jsonDecode(result.stdout) as List;
      final pr =
          list
              .whereType<Map>()
              .where(
                (m) =>
                    m['headRefOid'] == head && m['isCrossRepository'] == false,
              )
              .firstOrNull ??
          {};
      if (!allowed()) return 'waiting';
      // Nothing to deliver is a valid end for a task that was already
      // resolved or cannot go on. Settling it decides which.
      if (pr.isEmpty &&
          _localId != null &&
          jobs.any(
            (j) => j['session'] == s.id && SupervisorQueue.current(j) != null,
          ) &&
          const {
            'BLOQUEADO',
            'YA_RESUELTO',
          }.contains(SupervisorQueue.verdict(s)?.state)) {
        notes.remove(project.id);
        return 'finished';
      }
      final issue = deliveryIssue(
        pr,
        checkout.branch,
        head,
        s.supervisedDelivery == 'merge',
      );
      notes[project.id] = '${pr["url"] ?? ""} ${issue ?? pr["state"]}';
      if (issue == null) return 'finished';
      if (issue == 'Automerge en espera' || s.isRunning) return 'waiting';
      if (!autonomous || overBudget) return 'waiting';
      final n = _attempts[s.id] ?? 0;
      if (n >= 3) {
        notes[project.id] =
            '${notes[project.id]} · 3 intentos de reparación sin resolver';
        return 'failed';
      }
      _attempts[s.id] = n + 1;
      _record('repair', project: project.id, detail: issue);
      await _save();
      if (allowed() && autonomous && !overBudget) {
        unawaited(
          ProjectsStore.instance.replyInSession(
            project.id,
            s.id,
            'Supervisor · $issue. Corrige el problema en este mismo worktree y devuelve URL y evidencia. Respeta checks y revisiones. Si hay un bloqueo externo, informa cuál.',
          ),
        );
      }
    } catch (_) {
      if (allowed()) {
        notes[project.id] =
            'Sin verificar PR · revisa worktree y acceso de gh. Reintento en 1 min.';
      }
    }
    return 'waiting';
  }

  static const checkoutRetry =
      'Supervisor · REQ-0013: se corrigió la validación del worktree. Reintenta git status y continúa el paso pendiente en la misma rama con los permisos existentes. Si falla, informa el nuevo error.';

  static bool needsCheckoutRetry(Session s) {
    if (s.supervisedDelivery.isEmpty ||
        s.isRunning ||
        s.planMode ||
        s.planAwaitingDecision ||
        s.pendingPermission != null ||
        s.status != SessionStatus.running ||
        s.pendingDecisions.length != 1 ||
        s.decisions.any((d) => d.answer == checkoutRetry)) {
      return false;
    }
    final d = s.pendingDecisions.single;
    final text = d.detail.toLowerCase();
    return d.kind == SessionDecisionKind.permission &&
        !d.blocking &&
        d.toolName.isEmpty &&
        d.toolInput.isEmpty &&
        text.contains('worktree') &&
        (text.contains('req-0013') ||
            text.contains('workspace changed') ||
            (text.contains('refrescar') &&
                text.contains('bash') &&
                text.contains('write')));
  }

  static ({String answer, bool? approve, String? reopen})? automaticDecision(
    Session s,
  ) {
    if (s.pendingDecisions.isEmpty ||
        s.pendingPermission != null ||
        s.planMode ||
        s.planAwaitingDecision ||
        s.status != SessionStatus.running) {
      return null;
    }
    final d = s.pendingDecisions.first;
    if (!d.blocking && s.isRunning) return null;
    final text = '${d.title} ${d.detail} ${d.toolInput}';
    final external = RegExp(
      r'\b(push|publish|publicar|subir|desplegar|deploy|merge|release|producci[oó]n|production|borrar|eliminar|delete|reset|force|secrets?)\b',
      caseSensitive: false,
    );
    if (d.kind == SessionDecisionKind.permission) {
      if (!d.blocking) return null;
      final allow =
          !NodeDecisionNotes.isRuleBlock(text) &&
          (const {
                'read',
                'edit',
                'write',
                'multiedit',
                'glob',
                'grep',
                'ls',
                'webfetch',
                'websearch',
                'apply_patch',
              }.contains(d.toolName.toLowerCase()) ||
              (d.toolName.toLowerCase() == "bash" &&
                  RegExp(
                    r"^(?:(?:flutter|dart) (?:test|analyze)|cargo (?:test|check|clippy)|git (?:status|diff))$",
                  ).hasMatch(d.toolInput.trim())));
      return (answer: allow ? 'allow' : 'deny', approve: allow, reopen: null);
    }
    final nodes = s.resolutionCase?.nodes ?? const <WorkNode>[];
    if (d.kind == SessionDecisionKind.approval) {
      final step = nodes.where((n) => n.id == d.workNodeId).firstOrNull;
      if (step == null ||
          external.hasMatch('$text ${step.instruction}') ||
          !RegExp(
            r'^(implementar|implementation|aplicar|verificar|auditar|test|review|fix)(-|$)',
          ).hasMatch(step.id)) {
        return null;
      }
      return (answer: 'allow', approve: true, reopen: null);
    }
    final implementations = nodes.where(
      (n) =>
          n.status == WorkNodeStatus.done &&
          (n.kind == WorkNodeKind.implementation ||
              const {
                'implementar',
                'aplicar',
                'implementation',
              }.contains(n.id)),
    );
    final repair =
        !d.blocking &&
        implementations.length == 1 &&
        RegExp(
          r'reabr|reopen|repar|correcci|correg|defect|hallazgo|no.go|fix',
          caseSensitive: false,
        ).hasMatch(d.detail);
    const prefix = 'Supervisor YOLO · ';
    if (s.decisions
            .where(
              (old) =>
                  old.workNodeId == d.workNodeId &&
                  old.detail == d.detail &&
                  old.answer.startsWith(prefix),
            )
            .length >=
        2) {
      return null;
    }
    final target = repair ? implementations.single.id : null;
    final action = target == null
        ? 'Resuelve lo técnico según el objetivo y los acuerdos existentes.'
        : 'Se reabrió el paso $target. Deja al implementador los defectos y pruebas pendientes en tu salida y termina tu paso si su contrato está listo. Repite las auditorías después de corregir.';
    return (
      answer:
          '$prefix$action No amplíes permisos ni publiques. Si falta una decisión de negocio, registra el bloqueo y sigue con el resto aprobado. No inventes reglas ni declares éxito sin pruebas.',
      approve: null,
      reopen: target,
    );
  }

  Future<void> resolve(
    String project,
    Session s,
    String decisionId,
    String answer,
    bool? approve,
    String? reopen,
  ) async {
    if (!_canAct(project, s.id) || !_answering.add(decisionId)) return;
    final decision = s.pendingDecisions
        .where((d) => d.id == decisionId)
        .firstOrNull;
    try {
      final store = ProjectsStore.instance;
      if (decision == null || store.isSessionStopped(s.id)) return;
      final result = store.answerSessionDecision(
        project,
        s.id,
        decisionId,
        answer: answer,
        approve: approve,
        reopenNodeId: reopen,
      );
      final event = approve == true
          ? 'approved'
          : approve == false
          ? 'denied'
          : reopen != null
          ? 'reopened'
          : 'answered';
      _record(
        event,
        project: project,
        decision: decisionId,
        detail: ApiText.visible(
          [decision.title, ?reopen, answer].join(' · '),
          420,
        ),
      );
      notifyListeners();
      await _save();
      final failure = await result;
      if (failure != null && linked) {
        _record(
          'error',
          project: project,
          decision: decisionId,
          detail: ApiText.visible(failure, 240),
        );
        await _save();
      }
    } catch (_) {
      offline = true;
    } finally {
      _answering.remove(decisionId);
      notifyListeners();
    }
  }

  static String phaseOf(Session s) {
    if (s.status == SessionStatus.failed) return 'failed';
    if (s.status == SessionStatus.finished) return 'finished';
    if (s.pendingPermission != null || s.pendingDecisions.isNotEmpty) {
      return 'waiting';
    }
    final last = s.messages.lastOrNull;
    if (last?.role.name == 'system' &&
        last!.text.contains('La sesión espera y reintenta sola')) {
      return 'credits';
    }
    return s.isRunning ? 'running' : 'waiting';
  }
}
