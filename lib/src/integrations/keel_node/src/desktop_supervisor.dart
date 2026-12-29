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
  List<SupervisorGoal> objectives = [];
  final _checks = <String, DateTime>{};
  final _attempts = <String, int>{};
  final notes = <String, String>{};
  int parallel = 3;
  bool paused = false;
  bool autoResume = true, recover = true, report = true;
  bool get expired => _expired;
  String? _lastSaved;
  Future<void> configure({bool? credits, bool? restart, bool? summary}) async {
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
    if (!paused || !active || busy || _expired || stopping) return;
    _busy = true;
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
        if (stopping || !linked) {
          cancelSession(job['project'], sid);
          return;
        }
        if (ok) _pausedIds.remove(sid);
      }
      paused = _pausedIds.isNotEmpty;
      await _save();
    } catch (_) {
      offline = true;
    } finally {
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
    if (!_expired) _cancelOwned();
    _client = null;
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
      unawaited(refresh());
    });
  }

  Future<void> _save() async {
    if (linked) {
      if (_window == null && _owned.isEmpty) return;
      final data = <String, dynamic>{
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
      final encoded = jsonEncode(data);
      if (_lastSaved == encoded) return;
      await KeelStore.instance!.put(_key, data);
      _lastSaved = encoded;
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
    _window = next;
    if (!_expired && jobs.any((j) => j['phase'] == 'stopped')) {
      _cancelOwned();
    }
    for (final j in jobs.where((j) => terminal(j['phase']))) {
      _owned.remove(j['project']);
    }
    if (!active && jobs.isNotEmpty) {
      paused = false;
      _pausedIds.clear();
      if (report) {
        finalReport ??= jobs
            .map((j) {
              final project = projects
                  .where((p) => p.id == j['project'])
                  .firstOrNull;
              return '${project?.name ?? j["project"]} · ${j["phase"]}\n${j["goal"]}\n${progress(j)}';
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
    if (!active || _expired) return;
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
          _owned.addAll(Map<String, String>.from(saved['owned'] as Map));
          _stopping = saved['stopping'] as String?;
          if (!recover && active) _stopping = id;
          for (final sid in _owned.values) {
            boundRetries(sid);
          }
          if (stopping && !_expired) _cancelOwned();
          _arm();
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

  Future<void> _advance(SupervisorMap job) async {
    final projectId = job['project'] as String;
    final project = projects.where((p) => p.id == projectId).firstOrNull;
    final key = {'id': id, 'project': projectId};
    if (job['phase'] == 'queued') {
      if (paused) return;
      if (!hasSlot(projectId) || _expired) return;
      final objective = objectives
          .where((o) => o.repos.contains(projectId))
          .firstOrNull;
      final goal = objective?.prompt(projectId) ?? job['goal'];
      await _request({...key, 'action': 'claim'});
      if (_expired || stopping || !linked || paused) return;
      if (project != null &&
          projects
                  .where(
                    (p) => p.name.toLowerCase() == project.name.toLowerCase(),
                  )
                  .length ==
              1 &&
          !project.sessions.any((s) => s.isRunning)) {
        String? sid;
        if (objective != null && objective.workflows.containsKey(projectId)) {
          try {
            sid = await ProjectsStore.instance.startSupervised(
              projectId,
              objective.workflows[projectId]!,
              objective.delivery,
              '$goal\nSupervisor: ejecuta el workflow punto por punto, primero problemas complejos y contratos API, UI al final. Coordina dependencias con las otras sesiones sin modificar sus repositorios. Corrige hallazgos y repite pruebas y auditoría. Solo trabaja en tu worktree. Termina con PR y su URL. ${objective.delivery == "merge" ? "Automerge autorizado tras pruebas y revisiones aprobadas, sin saltar protecciones." : "Deja el PR en borrador."} Sin despliegue. No empieces unidades nuevas desde $until.',
              () =>
                  linked &&
                  !stopping &&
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
                    '$goal\n\nSupervisor · ${project.name}. Modo YOLO local. Resuelve los problemas técnicos sin preguntar. Si una auditoría falla, devuelve los hallazgos al implementador y vuelve a verificar. Ante una decisión de negocio faltante, registra el bloqueo y sigue con el resto aprobado. Trabaja solo en este proyecto y con las decisiones aprobadas. Verifica los cambios y deja un resumen con evidencias y pendientes. No publiques ni despliegues. No inicies trabajo nuevo desde $until. Termina lo que ya esté en curso.',
              },
            ),
          );
          if (ok && data['sessionId'] is String)
            sid = data['sessionId'] as String;
        }
        if (sid != null) {
          if (!linked || stopping || id != key['id']) {
            cancelSession(projectId, sid);
            return;
          }
          boundRetries(sid);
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
    if (session != null &&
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
      final reply = automaticDecision(session);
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
        !_expired) {
      phase = await _reviewDelivery(project, session);
      if (id != key['id'] || !linked || paused || stopping || _expired) return;
      await _save();
    }
    if (phase == 'credits' && !autoResume && !paused) {
      await pauseRun();
      return;
    }
    if (phase != job['phase'] && !stopping && !_expired) {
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
        pr['mergeStateStatus'] == 'DIRTY')
      return 'Resuelve revisiones o conflictos';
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
      final issue = deliveryIssue(
        pr,
        checkout.branch,
        head,
        s.supervisedDelivery == 'merge',
      );
      notes[project.id] = '${pr["url"] ?? ""} ${issue ?? pr["state"]}';
      if (issue == null) return 'finished';
      if (issue == 'Automerge en espera' || s.isRunning) return 'waiting';
      final n = _attempts[s.id] ?? 0;
      if (n >= 3) {
        notes[project.id] =
            '${notes[project.id]} · 3 intentos de reparación sin resolver';
        return 'failed';
      }
      _attempts[s.id] = n + 1;
      await _save();
      if (allowed())
        unawaited(
          ProjectsStore.instance.replyInSession(
            project.id,
            s.id,
            'Supervisor · $issue. Corrige el problema en este mismo worktree y devuelve URL y evidencia. Respeta checks y revisiones. Si hay un bloqueo externo, informa cuál.',
          ),
        );
    } catch (_) {
      if (allowed())
        notes[project.id] =
            'Sin verificar PR · revisa worktree y acceso de gh. Reintento en 1 min.';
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
        s.decisions.any((d) => d.answer == checkoutRetry))
      return false;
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
    try {
      final store = ProjectsStore.instance;
      if (store.isSessionStopped(s.id)) return;
      await store.answerSessionDecision(
        project,
        s.id,
        decisionId,
        answer: answer,
        approve: approve,
        reopenNodeId: reopen,
      );
    } catch (_) {
      offline = true;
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
