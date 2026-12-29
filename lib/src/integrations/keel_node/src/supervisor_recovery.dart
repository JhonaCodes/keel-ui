part of '../keel_node.dart';

/// Old clients abandoned supervised workflows on disconnect, even on a normal
/// app quit. Only the precise interruption marker and matching local workflow
/// identify this case. Never use a server-supplied session ID by itself.
extension InterruptedSupervisor on DesktopSupervisor {
  String? _interruptedStep(String project, Session s) {
    final o = objectives.where((o) => o.repos.contains(project)).singleOrNull;
    final last = s.messages.lastOrNull;
    final flow = s.resolutionCase;
    if (_localId != null ||
        !linked ||
        stopping ||
        paused ||
        wasCancelled ||
        expired ||
        endedByTime ||
        overBudget ||
        o == null ||
        o.text.trim().isEmpty ||
        !const {'merge', 'pr'}.contains(o.delivery) ||
        o.delivery != s.supervisedDelivery ||
        o.workflows[project] != s.workflowId ||
        s.isRunning ||
        s.status != SessionStatus.failed ||
        s.pendingPermission != null ||
        s.pendingDecisions.isNotEmpty ||
        s.decisions.any((d) => d.status == SessionDecisionStatus.denied) ||
        last?.role.name != 'error' ||
        last?.text != 'Supervisor · jornada detenida' ||
        !s.request.startsWith('${o.text}\nGrupo: ${o.group}.') ||
        !s.request.contains('desde $until.\nWorktree exclusivo: ') ||
        flow == null ||
        !flow.preflight.ready ||
        flow.status != ResolutionCaseStatus.active ||
        flow.nodes.any(
          (n) =>
              n.status != WorkNodeStatus.pending &&
              n.status != WorkNodeStatus.done,
        )) {
      return null;
    }
    final done = flow.nodes
        .where((n) => n.status == WorkNodeStatus.done)
        .map((n) => n.id)
        .toSet();
    return flow.nodes
        .where(
          (n) =>
              n.status == WorkNodeStatus.pending &&
              n.dependencyIds.every(done.contains),
        )
        .firstOrNull
        ?.id;
  }

  void _retryInterrupted(String project, String sid, String step) {
    boundRetries(sid);
    _record('resumed', project: project, detail: step);
    unawaited(
      retryStep(project, sid, step).then<void>(
        (failure) {
          if (failure != null && linked) {
            notes[project] = ApiText.visible(failure, 180);
            _changed();
          }
        },
        onError: (Object _) {
          if (linked) {
            _record('error', project: project, detail: step);
            _changed();
          }
        },
      ),
    );
  }

  // Direct upgrade with an active server window and a local ownership record.
  Future<bool> _resumeLegacyStep(Project p, Session s) async {
    if (!recover || !_canAct(p.id, s.id) || !autonomous) return false;
    final step = _interruptedStep(p.id, s);
    final key = 'reattach_${s.id}';
    if (step == null || _attempts.containsKey(key)) return false;
    try {
      await validateWorker(p, s);
    } catch (_) {
      if (_canAct(p.id, s.id)) {
        notes[p.id] = 'No se pudo verificar el workflow o el worktree.';
        _record('error', project: p.id, detail: notes[p.id]);
      }
      return false;
    }
    _attempts[key] = 1;
    await _save();
    if (recover &&
        autonomous &&
        _canAct(p.id, s.id) &&
        jobs.any(
          (j) =>
              j['project'] == p.id &&
              j['session'] == s.id &&
              sessionFor(j) == s,
        )) {
      _retryInterrupted(p.id, s.id, step);
    }
    return true;
  }

  // When the API has already acknowledged failure, leave that record intact.
  // A deliberate resume from history creates a local continuation, never a
  // second workflow or a fresh checkout.
  Map<String, String> get _steps {
    final fleet = _fleet;
    if (_localId != null ||
        fleet == null ||
        !fleet.ready ||
        active ||
        jobs.isEmpty ||
        jobs.length > parallel.clamp(1, 2) ||
        fleet.used + jobs.length > fleet.capacity) {
      return {};
    }
    final steps = <String, String>{};
    for (final j in jobs) {
      final project = j['project'] as String;
      final session = sessionFor(j);
      if (j['phase'] != 'failed' ||
          session == null ||
          steps.containsKey(project) ||
          fleet.runs.any(
            (r) =>
                r != this &&
                r.jobs.any(
                  (other) =>
                      other['session'] == session.id ||
                      r.active &&
                          other['project'] == project &&
                          other['goal'] == j['goal'],
                ),
          )) {
        return {};
      }
      final step = _interruptedStep(project, session);
      if (step == null ||
          !objectives.any(
            (o) => o.repos.contains(project) && o.text == j['goal'],
          )) {
        return {};
      }
      steps[project] = step;
    }
    return steps;
  }

  bool get canRecoverInterrupted => _steps.isNotEmpty;

  DesktopSupervisor? get continuation {
    if (id == null || active || status != 'failed') return null;
    return _fleet?._local.where((other) {
      final first = other.events.firstOrNull;
      return first?['event'] == 'resumed' && first?['detail'] == id;
    }).firstOrNull;
  }

  Future<DesktopSupervisor> recoverInterrupted() async {
    final source = id;
    final steps = _steps;
    final fleet = _fleet;
    if (fleet == null || source == null || steps.isEmpty) {
      throw StateError('No hay sesiones interrumpidas disponibles.');
    }
    final sessions = {
      for (final j in jobs) j['project'] as String: sessionFor(j)!,
    };
    for (final entry in sessions.entries) {
      await validateWorker(
        projects.singleWhere((p) => p.id == entry.key),
        entry.value,
      );
    }
    if (source != id ||
        fleet != _fleet ||
        !mapEquals(steps, _steps) ||
        jobs.any((j) => sessionFor(j) != sessions[j['project']])) {
      throw StateError('Cambió la jornada.');
    }
    final run = fleet.create()
      .._localId = generateUuidV4()
      .._busy = true;
    fleet._bind(run, _client!, _host!);
    final snapshot = jsonDecode(jsonEncode(_snapshot())) as SupervisorMap;
    snapshot['window']['id'] = run._localId;
    snapshot['started'] = DateTime.now().toIso8601String();
    snapshot['ended'] = null;
    snapshot['report'] = null;
    snapshot['events'] = [];
    snapshot['owned'] = {for (final s in sessions.entries) s.key: s.value.id};
    for (final job in snapshot['window']['jobs']) {
      job['phase'] = 'starting';
    }
    // This is an explicit resume, even when automatic restart was disabled.
    snapshot['recover'] = true;
    run._restore(snapshot);
    run.recover = recover;
    run._record('resumed', detail: source);
    fleet._local.add(run);
    try {
      await run._save();
    } catch (_) {
      fleet._discard(run);
      rethrow;
    }
    try {
      if (!run.linked ||
          run.expired ||
          run.stopping ||
          run.wasCancelled ||
          run.paused ||
          run.overBudget ||
          fleet.used > fleet.capacity ||
          run.jobs.any((j) => run.sessionFor(j) != sessions[j['project']])) {
        throw StateError('Las sesiones cambiaron durante la recuperación.');
      }
      for (final entry in sessions.entries) {
        run._retryInterrupted(entry.key, entry.value.id, steps[entry.key]!);
      }
    } finally {
      run._busy = false;
      run._changed();
      if (run.linked) unawaited(run.refresh());
    }
    return run;
  }
}
