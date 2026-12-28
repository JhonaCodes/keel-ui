part of '../keel_node.dart';

typedef SupervisorMap = Map<String, dynamic>;

/// The API owns the window. Only this desktop has access to its project
/// folders. CoreEngine owns provider backoff and resumes the same turn.
class DesktopSupervisor extends ChangeNotifier {
  static final instance = DesktopSupervisor();
  KeelApiClient? _client;
  NodeLinkHost? _host;
  Timer? _poll, _deadline;
  bool _busy = false, offline = false;
  SupervisorMap? _window;
  String? _stopping;
  final _owned = <String, String>{};
  List<SidebarGroupSlot> groups = const [];
  String progress(SupervisorMap job) {
    final session = projects
        .where((p) => p.id == job['project'])
        .firstOrNull
        ?.sessions
        .where((s) => s.id == job['session'])
        .firstOrNull;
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
  String get _key => 'supervisor_v1_${_client!.nodeId}';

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
    _cancelOwned();
    _client = null;
    _host = null;
    groups = const [];
    _window = null;
    _owned.clear();
    _stopping = null;
    notifyListeners();
  }

  void cancelSession(String project, String sid) =>
      ProjectsStore.instance.stopSession(project, sid);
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
  }

  void _arm() {
    _deadline?.cancel();
    if (!active || until == null || _expired) return;
    _deadline = Timer(until!.difference(DateTime.now()), () {
      _cancelOwned();
      unawaited(refresh());
    });
  }

  Future<void> _save() async {
    if (linked) {
      await KeelStore.instance!.put(_key, {
        'window': _window,
        'owned': Map.of(_owned),
        'stopping': _stopping,
      });
    }
  }

  Future<void> _request([SupervisorMap? body]) async {
    final api = _client!;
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
      _cancelOwned();
      _owned.clear();
      _stopping = null;
    }
    _window = next;
    if (_expired || jobs.any((j) => j['phase'] == 'stopped')) {
      _cancelOwned();
    }
    for (final j in jobs.where((j) => terminal(j['phase']))) {
      _owned.remove(j['project']);
    }
    _arm();
    await _save();
    notifyListeners();
  }

  Future<void> start(DateTime end, Map<String, String> goals) => refresh(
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
    if (!active) return;
    _stopping = id;
    _cancelOwned();
    notifyListeners();
    await _save();
    await refresh();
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
          _window = saved['window'] as SupervisorMap?;
          _owned.addAll(Map<String, String>.from(saved['owned'] as Map));
          _stopping = saved['stopping'] as String?;
          if (_expired || stopping) _cancelOwned();
          _arm();
        }
      }
      if (_expired) _cancelOwned();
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
      if (!active) {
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

  Future<void> _advance(SupervisorMap job) async {
    final projectId = job['project'] as String;
    final project = projects.where((p) => p.id == projectId).firstOrNull;
    final key = {'id': id, 'project': projectId};
    if (job['phase'] == 'queued') {
      await _request({...key, 'action': 'claim'});
      if (_expired || stopping || !linked) return;
      if (project != null &&
          projects
                  .where(
                    (p) => p.name.toLowerCase() == project.name.toLowerCase(),
                  )
                  .length ==
              1 &&
          !project.sessions.any((s) => s.isRunning)) {
        final (ok, _, data) = await _host!.run(
          KeelCommand.create(
            nodeId: _client!.nodeId,
            type: KeelCommandType.sessionStart,
            payload: {
              'project': project.name,
              'prompt':
                  '${job["goal"]}\n\nSupervisor · ${project.name}. Trabaja solo en este proyecto y con las decisiones aprobadas. Verifica los cambios y deja un resumen con evidencias y pendientes. No publiques ni despliegues. Corte local: $until.',
            },
          ),
        );
        final sid = data['sessionId'];
        if (ok && sid is String) {
          if (!linked || stopping || _expired || id != key['id']) {
            cancelSession(projectId, sid);
            return;
          }
          _owned[projectId] = sid;
          await _save();
        }
      }
    }
    // A server snapshot alone must never authorize control of an unrelated local session.
    final sid = _owned[projectId];
    if (job['session'] != null && job['session'] != sid) return;
    final session = projects
        .where((p) => p.id == projectId)
        .firstOrNull
        ?.sessions
        .where((s) => s.id == sid)
        .firstOrNull;
    final phase = session == null ? 'failed' : phaseOf(session);
    if (phase != job['phase'] && !stopping && !_expired) {
      await _request({
        ...key,
        'action': 'report',
        'phase': phase,
        'session': sid,
      });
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
