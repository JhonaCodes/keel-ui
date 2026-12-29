part of 'runtime.dart';

extension WorkspacePolicy on WorkspaceRuntime {
  Future<String> revision(Binding b) async {
    try {
      final sha = await registry.git(b.root, ['rev-parse', 'HEAD']);
      final dirty = await registry.git(b.root, [
        'status',
        '--porcelain',
        '--untracked-files=normal',
      ]);
      return dirty.isEmpty ? sha : '$sha+dirty';
    } catch (_) {
      return 'unknown';
    }
  }

  Future<WorkspaceAccess?> restore(Project p, String session) async {
    final row = await db.get(key(p.id, session));
    if (row == null || row['space'] == null) return null;
    final b = await binding(p);
    if (row['scope'] == b.scope) return access(p, session);
    return WorkspaceAccess(
      namespace: row['namespace'] ?? digest(key(p.id, session)),
      secretNames: const {},
      online: false,
    );
  }

  Future<WorkspaceAccess?> access(Project p, String session) async {
    final b = await binding(p);
    final row = await db.get(key(p.id, session));
    if (row?['scope'] != b.scope) throw StateError('Reassigned workspace');
    if (b.space == null) return null;
    final s = b.effectiveSpace;
    final covered =
        s.nui &&
        row?['hash'] != null &&
        await db.get(
              'space_read_${b.namespace}_${row!['provider']}_${row['hash']}',
            ) !=
            null;
    return WorkspaceAccess(
      namespace: b.namespace,
      online: row?['offline'] != true,
      secretNames: s.grants
          .split(RegExp(r'[\s,]+'))
          .where((v) => v.isNotEmpty)
          .toSet(),
      coveredHooks: covered ? {'nui-agents-base-loader'} : {},
    );
  }

  Future<void> delivered(
    String project,
    String session,
    String provider,
  ) async {
    final k = key(project, session);
    final row = await db.get(k);
    if (row != null && row['provider'] == provider) {
      await db.put(k, {
        ...row,
        'delivered': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  Future<void> usage(WorkspaceMeasurement m) async {
    final k = key(m.project, m.session);
    final pending = _queue[k] ?? Future<void>.value();
    final next = pending.then((_) => _measure(m, k)).catchError((Object _) {});
    _queue[k] = next;
    await next;
    if (identical(_queue[k], next)) _queue.remove(k);
  }

  Future<void> _measure(WorkspaceMeasurement m, String k) async {
    final row = await db.get(k);
    if (row == null || row['namespace'] == null) return;
    final task = digest(m.instruction);
    final cache = '${m.cacheRead}/${m.cacheWrite}';
    final model = '${m.provider}/${m.model}';
    final revision = '${row['code']}/${row['revision']}/${row['codingHash']}';
    final key = 'space_measure_${row['namespace']}_${digest(m.id)}';
    if (await db.get(key) != null) return;
    final group =
        'space_baseline_${digest(jsonEncode([row['namespace'], task, model, revision, cache]))}';
    final previous = await db.get(group);
    final comparable =
        m.reported &&
        row['code'] != 'unknown' &&
        !row['code'].toString().endsWith('+dirty');
    final record = <String, dynamic>{
      'task': task,
      'model': model,
      'revision': revision,
      'cache': cache,
      'input': m.input,
      'output': m.output,
      'reported': m.reported,
      'ms': m.duration,
      'time': DateTime.now().toUtc().toIso8601String(),
      'total': m.input + m.output,
      'session': m.session,
      'execution': m.execution,
    };
    if (comparable && previous == null) await db.put(group, record);
    await db.put(key, record);
    final tools = WorkspaceTools(
      workspaceId: row['namespace'],
      projectId: m.project,
      root: Directory.current.path,
      store: db,
    );
    WorkspaceToolSample sample(Json v) => WorkspaceToolSample(
      task: task,
      model: model,
      revision: revision,
      cache: cache,
      inputTokens: v['input'],
      outputTokens: v['output'],
      toolTokens: 0,
      modelCalls: 1,
    );
    if (m.reported) {
      await tools.recordUsage(
        sample(record),
        baseline: comparable && previous != null ? sample(previous) : null,
      );
    }
  }

  Future<String> review(
    Project p,
    String session,
    String tool,
    String input,
  ) async {
    final b = await binding(p);
    Future<String> run(List<String> args) async {
      try {
        return await registry.git(b.root, args);
      } catch (_) {
        return 'unavailable';
      }
    }

    final branch = await run(['branch', '--show-current']);
    final sha = await run(['rev-parse', 'HEAD']);
    final status = await run(['status', '--short']);
    final upstream = await run(['rev-parse', '--verify', '@{upstream}']);
    final range = upstream == 'unavailable' ? 'HEAD^..HEAD' : '$upstream..HEAD';
    final files = await run(['diff', '--name-status', range]);
    final desc = await run(['log', '-1', '--format=%s']);
    return '${b.effectiveSpace.name} · ${b.repo}\n$branch · $sha\n$desc\n$files\n$status\n$tool · $input';
  }

  Future<String?> mergeCheck(Binding b, String input) async {
    final id = checkedPr(input, b.repo);
    if (id == null || b.space?.network != true)
      return 'NUI · Verify PR number, exact repository and GitHub access.';
    final tools = await catalog(b);
    final args = {'pr': id};
    final status = await tools.run('github.pr_status', args);
    final threads = await tools.run('github.review_threads', args);
    if (status['ok'] != true || threads['ok'] != true) {
      return 'NUI · Cannot verify PR checks.';
    }
    return mergeReason(status['result'], threads['result']);
  }
}

String? mergeReason(Json status, Json threads) {
  if (status['state'] != 'OPEN' ||
      status['reviewDecision'] != 'APPROVED' ||
      threads['pending'] != 0 ||
      threads['truncated'] != false) {
    return 'NUI · Approval or review resolution pending.';
  }
  final checks = status['statusCheckRollup'] as List?;
  if (checks == null ||
      checks.isEmpty ||
      status['mergeStateStatus'] != 'CLEAN' ||
      checks.any(
        (c) => !{
          'SUCCESS',
          'NEUTRAL',
          'SKIPPED',
        }.contains(c['conclusion'] ?? c['state']),
      )) {
    return 'NUI · CI or merge checks pending.';
  }
  return null;
}

int? checkedPr(String input, String? repo) {
  if (repo == null) return null;
  try {
    final value = jsonDecode(input);
    if (value is Map) {
      if (value['command'] is String) return checkedPr(value['command'], repo);
      if ('${value["owner"]}/${value["repo"]}'.toLowerCase() != repo)
        return null;
      return int.tryParse('${value["pull_number"] ?? value["pullNumber"]}');
    }
  } on FormatException {
    /* CLI */
  }
  final cmd = input.trim().split(RegExp(r'\s+'));
  if (cmd.length < 4 || cmd.take(3).join(' ') != 'gh pr merge') return null;
  final uri = Uri.tryParse(cmd[3]);
  final number = int.tryParse(cmd[3]);
  if (number == null &&
      (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'github.com' ||
          uri.pathSegments.length != 4 ||
          uri.pathSegments.take(2).join('/').toLowerCase() != repo ||
          uri.pathSegments[2] != 'pull'))
    return null;
  for (int i = 4; i < cmd.length; i++) {
    final part = cmd[i];
    if ({'--squash', '--merge', '--rebase', '--delete-branch'}.contains(part))
      continue;
    if (part == '-R' || part == '--repo') {
      if (++i >= cmd.length || cmd[i].toLowerCase() != repo) return null;
    } else if (part.toLowerCase() != '--repo=$repo') {
      return null;
    }
  }
  return number ?? int.tryParse(uri!.pathSegments.last);
}
