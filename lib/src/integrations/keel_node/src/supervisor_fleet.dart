part of '../keel_node.dart';

/// One local scheduler for this linked desktop. The API's original window
/// remains a peer, never overwritten by another desktop objective.
class SupervisorFleet extends ChangeNotifier {
  SupervisorFleet(this.legacy, {this.create = DesktopSupervisor.new});
  static final instance = SupervisorFleet(DesktopSupervisor.instance);
  final DesktopSupervisor legacy;
  final DesktopSupervisor Function() create;
  final _local = <DesktopSupervisor>[];
  Timer? _timer;
  int _cursor = 0;
  bool ready = false;
  bool restoreError = false;
  int _capacity = 3;
  int get capacity => _capacity;
  String get _node => base64Url.encode(utf8.encode(legacy._client!.nodeId));
  String get _prefix => 'supervisor_v2_${_node}_';

  List<DesktopSupervisor> get runs =>
      [if (legacy.id != null) legacy, ..._local]..sort(
        (a, b) => (b.started?.millisecondsSinceEpoch ?? 0).compareTo(
          a.started?.millisecondsSinceEpoch ?? 0,
        ),
      );
  List<DesktopSupervisor> get active => runs.where((r) => r.active).toList();
  int get used => active.fold(0, (n, r) => n + r.occupied);
  Future<void> setCapacity(int value) async {
    if (!ready || value < 1 || value > 8) throw ArgumentError('capacity');
    final client = legacy._client;
    await KeelStore.instance!.put('supervisor_capacity_$_node', {
      'value': value,
    });
    if (legacy._client != client) return;
    _capacity = value;
    notifyListeners();
    _tick();
  }

  void _bind(DesktopSupervisor run, KeelApiClient api, NodeLinkHost host) {
    run._fleet = this;
    run._client = api;
    run._host = host;
    run.addListener(notifyListeners);
  }

  void _discard(DesktopSupervisor run) {
    _local.remove(run);
    run.removeListener(notifyListeners);
    if (run.linked) run.detach(run._client!);
  }

  Future<void> attach(KeelApiClient api, NodeLinkHost host) async {
    if (legacy._client != null) detach(legacy._client!);
    _bind(legacy, api, host);
    final db = KeelStore.instance!;
    restoreError = false;
    try {
      final prefix = _prefix;
      final limit = await db.get('supervisor_capacity_$_node');
      final previous = await db.get(legacy._key);
      final records = await db.entriesWithPrefix(prefix);
      final layout = await db.get('sidebar_layout_project');
      if (legacy._client != api) return;
      _capacity = (limit?['value'] as int? ?? 3).clamp(1, 8);
      if (layout != null) {
        legacy.groups = SidebarLayout.fromJson(
          layout,
        ).slots.whereType<SidebarGroupSlot>().toList();
      }
      if (previous != null) legacy._restore(previous);
      for (final record in records) {
        try {
          final id = record.data['window']?['id'];
          if (id is! String ||
              id == legacy.id ||
              record.key != '$prefix$id' ||
              record.data['node'] != api.nodeId) {
            continue;
          }
          final child = create().._localId = id;
          _bind(child, api, host);
          child._restore(record.data);
          _local.add(child);
        } catch (_) {
          restoreError = true;
        }
      }
      // Don't launch over an unreadable reservation.
      ready = !restoreError;
    } catch (_) {
      if (legacy._client != api) return;
      restoreError = true;
    }
    notifyListeners();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
    _tick();
  }

  void _tick() {
    if (!legacy.linked) return;
    final pending = [
      legacy,
      ..._local.where((run) => run.active || run.stopping || run.offline),
    ];
    // Rotate first choice. A claim is reserved synchronously before its
    // first await, so even overlapping polls cannot allocate the last slot twice.
    final first = _cursor++ % pending.length;
    for (var i = 0; i < pending.length; i++) {
      unawaited(pending[(first + i) % pending.length].refresh());
    }
  }

  void detach(KeelApiClient api) {
    if (legacy._client != api) return;
    ready = false;
    _timer?.cancel();
    for (final run in [legacy, ..._local]) {
      run.removeListener(notifyListeners);
      run.detach(api);
    }
    _local.clear();
    notifyListeners();
  }

  Future<DesktopSupervisor> start({
    required List<SupervisorGoal> objectives,
    required DateTime until,
    String title = '',
    int parallel = 2,
    bool autonomous = true,
    int tokenBudget = 0,
    bool credits = true,
    bool recover = true,
    bool report = true,
  }) async {
    if (!ready || !legacy.linked) {
      throw StateError('Vincula este escritorio a Keel.');
    }
    final ids = objectives.expand((o) => o.repos).toList();
    if (ids.isEmpty ||
        ids.length > 8 ||
        ids.toSet().length != ids.length ||
        tokenBudget < 0 ||
        until.difference(DateTime.now()).inSeconds < 1 ||
        objectives.any(
          (o) =>
              o.text.trim().isEmpty ||
              o.repos.isEmpty ||
              !const ['local', 'pr', 'merge'].contains(o.delivery) ||
              o.repos.any(
                (id) =>
                    !legacy.projects.any((p) => p.id == id) ||
                    (o.delivery != 'local' && (o.workflows[id] ?? '').isEmpty),
              ),
        )) {
      throw ArgumentError(
        'Revisa el objetivo, los proyectos, el workflow y el horario.',
      );
    }
    for (final other in active) {
      for (final j in other.jobs) {
        if (!DesktopSupervisor.terminal(j['phase']) &&
            objectives.any(
              (o) =>
                  o.repos.contains(j['project']) && o.text.trim() == j['goal'],
            )) {
          throw StateError('Objetivo ya activo · ${other.title} · ${other.id}');
        }
      }
    }
    final run = create()
      .._localId = generateUuidV4()
      ..label = title.trim()
      ..parallel = parallel.clamp(1, 2)
      ..objectives = List.of(objectives)
      ..started = DateTime.now()
      ..autonomous = autonomous
      ..tokenBudget = tokenBudget
      ..autoResume = credits
      ..recover = recover
      ..report = report;
    _bind(run, legacy._client!, legacy._host!);
    run._window = {
      'id': run._localId,
      'until': until.millisecondsSinceEpoch ~/ 1000,
      'jobs': [
        for (final goal in objectives)
          for (final target in goal.repos) goal.job(target),
      ],
    };
    run._record('created');
    _local.add(run);
    try {
      await run._save();
      if (!run.linked) throw StateError('Escritorio desconectado.');
    } catch (_) {
      _discard(run);
      rethrow;
    }
    run._arm();
    notifyListeners();
    unawaited(run.refresh());
    return run;
  }

  Future<void> archiveLegacy() async {
    if (legacy.id == null ||
        legacy.active ||
        _local.any((r) => r.id == legacy.id)) {
      return;
    }
    final copy = create().._localId = legacy.id;
    _bind(copy, legacy._client!, legacy._host!);
    copy._restore(jsonDecode(jsonEncode(legacy._snapshot())));
    await copy._save();
    if (copy.linked) _local.add(copy);
  }
}

extension SupervisorStatus on DesktopSupervisor {
  String get title => label.isNotEmpty
      ? label
      : objectives.isNotEmpty
      ? objectives.map((o) => o.group).toSet().join(' · ')
      : jobs.map((j) => projectName(j['project'])).join(' · ');
  String projectName(String id) =>
      projects.where((p) => p.id == id).firstOrNull?.name ?? id;
  int get usedTokens => jobs.fold(
    _adviceTokens,
    (n, j) =>
        n +
        {...?(j['past'] as List?), j['session']}.fold(
          0,
          (sum, sid) =>
              sum +
              (_sessionOf(j['project'], sid)?.usage.tokens.totalTokens ?? 0),
        ),
  );
  bool get overBudget => tokenBudget > 0 && usedTokens >= tokenBudget;
  bool isolated(String project) =>
      objectives.any((o) => o.workflows.containsKey(project));
  int get occupied => jobs
      .where(
        (j) =>
            !DesktopSupervisor.terminal(j['phase']) &&
            (j['phase'] != 'queued' || _claiming == j['project']) &&
            (_resuming || !_pausedIds.contains(j['session'])),
      )
      .length;
  String get status {
    if (stopping) return 'cancelling';
    if (!active) {
      if (wasCancelled) return 'cancelled';
      if (jobs.any((j) => j['phase'] == 'failed')) return 'failed';
      if (jobs.any((j) => j['phase'] == 'stopped')) {
        return endedByTime ? 'cutoff' : 'cancelled';
      }
      if (jobs.expand(SupervisorQueue.of).any((i) => i['state'] != 'done')) {
        return 'partial';
      }
      return 'finished';
    }
    if (expired) return 'draining';
    if (offline) return 'offline';
    if (paused) return 'paused';
    if (overBudget) return 'budget';
    if (jobs.any(
      (j) =>
          !DesktopSupervisor.terminal(j['phase']) &&
          (sessionFor(j)?.pendingDecisions.isNotEmpty == true ||
              sessionFor(j)?.pendingPermission != null),
    )) {
      return 'decision';
    }
    for (final phase in ['credits', 'running', 'starting', 'waiting']) {
      if (jobs.any((j) => j['phase'] == phase)) return phase;
    }
    return 'queued';
  }

  String? get attention {
    for (final j in jobs) {
      if (DesktopSupervisor.terminal(j['phase'])) continue;
      final session = sessionFor(j);
      final note =
          session?.pendingDecisions.firstOrNull?.title ?? notes[j['project']];
      if (note != null) return '${projectName(j['project'])} · $note';
    }
    return null;
  }

  void _record(
    String event, {
    String? project,
    String? detail,
    String? decision,
    DateTime? at,
  }) {
    events.add({
      'at': (at ?? DateTime.now()).toIso8601String(),
      'event': event,
      'project': ?project,
      'detail': ?detail,
      'decision': ?decision,
    });
  }

  Future<void> append(SupervisorGoal goal) async {
    if (_localId == null ||
        !linked ||
        !active ||
        stopping ||
        wasCancelled ||
        expired ||
        goal.repos.isEmpty ||
        goal.text.trim().isEmpty ||
        goal.repos.toSet().length != goal.repos.length ||
        goal.repos.any(
          (id) =>
              !projects.any((p) => p.id == id) ||
              (goal.delivery != 'local' && (goal.workflows[id] ?? '').isEmpty),
        ) ||
        jobs.length + goal.repos.length > 8 ||
        goal.repos.any(
          (id) =>
              jobs.any((j) => j['project'] == id) ||
              _fleet!.active.any(
                (r) => r.jobs.any(
                  (j) =>
                      j['project'] == id &&
                      j['goal'] == goal.text &&
                      !DesktopSupervisor.terminal(j['phase']),
                ),
              ),
        ) ||
        !objectives.any((o) => o.delivery == goal.delivery)) {
      throw StateError(
        'Agrega proyectos distintos con la misma entrega a una jornada local activa.',
      );
    }
    objectives.add(goal);
    for (final project in goal.repos) {
      jobs.add(goal.job(project));
      _record('queued', project: project);
      _observed[project] = 'queued';
    }
    await _save();
    _changed();
    unawaited(refresh());
  }

  // Only the immutable per-run key can address a local window.
  void _transition(SupervisorMap? body) {
    if (id != _localId || (body != null && body['id'] != id)) {
      throw StateError('Stale supervisor');
    }
    if (body?['action'] == 'stop') {
      for (final j in jobs) {
        if (!DesktopSupervisor.terminal(j['phase'])) j['phase'] = 'stopped';
      }
      return;
    }
    if (_expired) {
      for (final j in jobs) {
        if (DesktopSupervisor.terminal(j['phase'])) continue;
        final session = sessionFor(j);
        if (session?.isRunning == true) continue;
        if (session?.status == SessionStatus.finished &&
            session!.supervisedDelivery.isNotEmpty) {
          notes.putIfAbsent(
            j['project'],
            () => 'Turno finalizado. El corte impidió verificar la entrega.',
          );
        }
        j['phase'] =
            session?.status == SessionStatus.finished &&
                session!.supervisedDelivery.isEmpty
            ? 'finished'
            : 'stopped';
      }
      return;
    }
    if (body == null) return;
    final job = jobs.singleWhere((j) => j['project'] == body['project']);
    if (body['action'] == 'claim' && job['phase'] == 'queued') {
      job['phase'] = 'starting';
    } else if (body['action'] == 'report' &&
        !DesktopSupervisor.terminal(job['phase'])) {
      job['phase'] = body['phase'];
      job['session'] = body['session'];
    } else {
      throw StateError('Invalid supervisor transition');
    }
  }
}
