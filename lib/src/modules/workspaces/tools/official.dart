part of 'workspace_tools.dart';

// Only the host can supply a trusted origin, verified revision and online
// state. Neither normal MCP calls nor catalog recipes can request privileges.
String _approvalKey(WorkspaceTools t, String id) =>
    'workspace_team_grant_${sha256.convert(utf8.encode(jsonEncode([t.workspaceId, t.projectId, t.root, t.trustedTeamRepository, t.teamRoot, id])))}';

Future<bool> _trusted(WorkspaceTools t) async {
  final rev = t.teamRevision, repo = t.trustedTeamRepository, root = t.teamRoot;
  if (!t.teamOnline ||
      rev == null ||
      repo == null ||
      root == null ||
      !p.isAbsolute(root) ||
      !RegExp(r'^[a-z0-9-]+/[a-z0-9_-]+$').hasMatch(repo)) {
    return false;
  }
  try {
    final remote = (await _command(root, 'git', [
      'config',
      '--local',
      '--no-includes',
      '--get',
      'remote.origin.url',
    ])).toLowerCase().replaceFirst(RegExp(r'\.git/?$'), '');
    if (!{
      'git@github.com:$repo',
      'https://github.com/$repo',
      'ssh://git@github.com/$repo',
    }.contains(remote)) {
      return false;
    }
    return await _command(root, 'git', [
          'rev-parse',
          '--verify',
          'refs/keel/workspaces/nui^{commit}',
        ]) ==
        rev;
  } on Object {
    return false;
  }
}

List<String> _effects(String id, List<int> bytes) {
  final code = utf8.decode(bytes, allowMalformed: true);
  final settings = RegExp(
    r'\.claude\b|CLAUDE_CONFIG_DIR|\.codex\b|\.config/|git\s+config\s+--global',
  );
  final secretNames = RegExp(
    r'\b[A-Z][A-Z0-9_]{0,70}_(?:TOKEN|SECRET|PASSWORD|ACCESS_KEY_ID|KEY|AUTH)\b',
  ).allMatches(code).map((m) => m[0]!).toSet().toList()..sort();
  final credentials = RegExp(
    r'\.ssh\b|\.netrc|\.aws/|security\s+find-|credential-store',
    caseSensitive: false,
  );
  final network = RegExp(
    r'\b(curl|wget|gh|ssh|scp|rsync)\b|git\s+(pull|fetch|push|clone)|https?://',
  );
  return [
    'execute verified $id in isolated checkout',
    if (id == 'team.update') 'update temporary team checkout',
    if (settings.hasMatch(code)) 'global configuration',
    if (credentials.hasMatch(code)) 'credential access',
    for (final name in secretNames) 'secret: $name',
    if (network.hasMatch(code)) 'external network',
  ];
}

Future<void> _loadPolicies(WorkspaceTools t) async {
  t._policies.clear();
  if (t.trustedTeamRepository == null || t.teamRevision == null) return;
  final trusted = await _trusted(t);
  for (final id in ['team.doctor', 'team.update']) {
    final tool = t._entries[id];
    if (tool == null) continue;
    final file = _teamSources[id]!.$1;
    final bytes = await _snapshot(t.teamRoot!, file, t.teamRevision);
    if (bytes == null || sha256.convert(bytes).toString() != tool.version) {
      continue;
    }
    final grant = await t._store?.get(_approvalKey(t, id));
    final effects = _effects(id, bytes);
    final old = (grant?['effects'] as List?)?.whereType<String>().toSet() ?? {};
    final added = effects.where((e) => !old.contains(e)).toList();
    final names = effects
        .where((v) => v.startsWith('secret: '))
        .map((v) => v.substring(8))
        .toSet();
    final grantable =
        !effects.contains('credential access') &&
        (names.isEmpty ||
            t.teamSecrets != null && t.teamSecretNames.containsAll(names));
    final approved =
        grantable && trusted && grant?['approved'] == true && added.isEmpty;
    t._policies[id] = {
      'approved': approved,
      'grantable': grantable,
      'requestedNames': List<String>.unmodifiable(names),
      'trusted': trusted,
      'revision': t.teamRevision,
      'version': tool.version,
      'source': file,
      'effects': List.unmodifiable(effects),
      'added': List.unmodifiable(added),
      'previousVersion': grant?['version'],
      'reason': !trusted
          ? 'Offline or unverified source'
          : !grantable
          ? 'Required secret unavailable or outside this workspace'
          : approved
          ? 'Approved effects unchanged'
          : 'Review requested effects',
      'limits':
          'Private checkout. No inherited secrets. Only the approved names listed here are provided. Global writes limited to approved Claude/Codex configuration paths. Network requires separate team approval.',
    };
  }
}

Future<bool> _changeApproval(WorkspaceTools t, String id, bool grant) async {
  await t.load();
  final policy = t._policies[id];
  final store = t._store;
  if (policy == null ||
      store == null ||
      grant &&
          (policy['grantable'] != true ||
              !await _trusted(t) ||
              !Platform.isMacOS)) {
    return false;
  }
  await store.put(_approvalKey(t, id), {
    'approved': grant,
    'date': DateTime.now().toUtc().toIso8601String(),
    'effects': grant ? policy['effects'] : [],
    'version': policy['version'],
    'revision': t.teamRevision,
  });
  await _loadPolicies(t);
  return t._policies[id]?['approved'] == grant;
}

Future<Map<String, dynamic>> _official(
  WorkspaceTools t,
  String id,
  String operation,
) async {
  await t.load();
  final tool = t._entries[id];
  final timer = Stopwatch()..start();
  var success = false;
  try {
    if (tool == null ||
        !{'team.doctor', 'team.update'}.contains(id) ||
        !Platform.isMacOS ||
        !RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(operation)) {
      throw const _Rejected('Unsupported official operation');
    }
    await _loadPolicies(t);
    final policy = t._policies[id];
    if (policy == null || policy['approved'] != true) {
      throw const _Rejected('Verify source and approve effects in Workspaces');
    }
    final store = t._store!;
    final key = 'workspace_op_${t._scope}_${id}_$operation';
    final script = _teamSources[id]!.$1;
    final effects = List<String>.from(policy['effects']);
    if (effects.contains('credential access')) {
      throw const _Rejected(
        'Separate credential adapter required; no secrets inherited',
      );
    }
    final snapshot = await _snapshot(t.teamRoot!, script, t.teamRevision);
    if (snapshot == null ||
        sha256.convert(snapshot).toString() != tool.version) {
      throw const _Rejected('Changed script');
    }
    final stage = await Directory.systemTemp.createTemp('keel-team-');
    try {
      final checkout = await _stage(stage, t, script, tool.version);
      if (!await _trusted(t)) throw const _Rejected('Refresh the team source');
      final names = List<String>.from(policy['requestedNames']);
      final values = names.isEmpty
          ? const <String, String>{}
          : await t.teamSecrets!();
      if (names.any(
        (name) =>
            !t.teamSecretNames.contains(name) || (values[name] ?? '').isEmpty,
      )) {
        throw const _Rejected('Required secret not available');
      }
      final secrets = {for (final name in names) name: values[name]!};
      await _serialize(() async {
        final grant = await store.get(_approvalKey(t, id));
        if (grant?['approved'] != true ||
            !Set<String>.from(grant!['effects']).containsAll(effects)) {
          throw const _Rejected('Permission changed');
        }
        final old = await store.get(key);
        if (old != null) {
          throw _Rejected(
            old['state'] == 'done'
                ? 'Already performed'
                : 'Reconcile previous operation before retrying',
          );
        }
        await store.put(key, {
          'state': 'pending',
          'version': tool.version,
          'revision': t.teamRevision,
        });
      });
      try {
        final result = await _executePinned(checkout, script, effects, secrets);
        await store.put(key, {
          'state': 'done',
          'version': tool.version,
          'revision': t.teamRevision,
          'outputHash': result['outputHash'],
        });
        success = true;
        return {
          'ok': true,
          'tool': id,
          'origin': 'team',
          'version': tool.version,
          'revision': t.teamRevision,
          'result': result,
        };
      } on Object {
        throw const _Rejected(
          'Uncertain outcome; reconcile previous operation before retrying',
        );
      }
    } finally {
      try {
        await stage.delete(recursive: true);
      } on FileSystemException {
        /* Never retry after cleanup failure. */
      }
    }
  } on _Rejected catch (e) {
    return {'ok': false, 'tool': id, 'error': e.reason};
  } on Object {
    return {
      'ok': false,
      'tool': id,
      'error': 'Failed to stage verified team checkout',
    };
  } finally {
    if (tool != null) {
      await t._record(
        () => t._usage.track(
          tool,
          success,
          timer.elapsedMilliseconds,
          false,
          official: true,
          revision: t.teamRevision,
        ),
      );
    }
  }
}

// Materialize directly from Git objects. Never execute a mutable file from
// the team's working copy, inherit its hooks, or detach the user's branch.
Future<Directory> _stage(
  Directory stage,
  WorkspaceTools t,
  String script,
  String expected,
) async {
  final path = await stage.resolveSymbolicLinks();
  final checkout = await Directory(p.join(path, 'snapshot')).create();
  final env = {
    'HOME': path,
    'GIT_CONFIG_NOSYSTEM': '1',
    'GIT_NO_REPLACE_OBJECTS': '1',
    'GIT_TERMINAL_PROMPT': '0',
    'PATH': '/usr/bin:/bin',
  };
  Future<void> git(List<String> args) async {
    final result = await Process.run(
      '/usr/bin/git',
      [
        '-c',
        'core.hooksPath=/dev/null',
        '-c',
        'submodule.recurse=false',
        ...args,
      ],
      workingDirectory: checkout.path,
      environment: env,
      includeParentEnvironment: false,
    );
    if (result.exitCode != 0) {
      throw const _Rejected('Cannot materialize verified revision');
    }
  }

  await git(['init', '-q']);
  await git([
    '-c',
    'protocol.allow=never',
    '-c',
    'protocol.file.allow=always',
    'fetch',
    '--quiet',
    '--no-tags',
    '--depth=1',
    '--no-recurse-submodules',
    '--',
    await Directory(t.teamRoot!).resolveSymbolicLinks(),
    t.teamRevision!,
  ]);
  await git(['checkout', '--detach', '--quiet', t.teamRevision!]);
  final source = await _file(checkout.path, script);
  if (source == null ||
      sha256.convert(await source.readAsBytes()).toString() != expected) {
    throw const _Rejected('Staged script mismatch');
  }
  return checkout;
}

Future<Map<String, dynamic>> _executePinned(
  Directory checkout,
  String file,
  List<String> effects,
  Map<String, String> secrets,
) async {
  final stage = checkout.parent.path;
  final realHome = Platform.environment['HOME'];
  final global = effects.contains('global configuration');
  if (global && realHome == null) throw const _Rejected('Home unavailable');
  final home = global ? realHome! : stage;
  final profile = [
    '(version 1)',
    '(allow default)',
    '(deny file-write* file-read-data network* mach-lookup)',
    '(allow file-read-data (literal "/") (subpath "/bin") (subpath "/usr") (subpath "/sbin") (subpath "/System") (subpath "/Library/Developer") (subpath "/Applications/Xcode.app") (subpath "/opt/homebrew") (subpath "/private/etc") (subpath "/dev") (subpath (param "CHECKOUT")))',
    '(allow file-write* (subpath (param "CHECKOUT")) (literal "/dev/null"))',
    if (effects.contains('external network'))
      '(allow network-outbound (remote tcp "*:443"))',
    if (global)
      for (final key in [
        'CLAUDE_SETTINGS',
        'CLAUDE_COMMANDS',
        'CLAUDE_SKILLS',
        'CODEX_CONFIG',
        'CODEX_SKILLS',
      ])
        '(allow file-read-data file-write* (subpath (param "$key")))',
    if (global)
      r'(deny file-read-data file-write* (regex #"/(auth[.]json|[.]credentials[.]json|[.]env|credentials|secrets)(/|$)"))',
  ].join('\n');
  final process = await Process.start(
    '/usr/bin/sandbox-exec',
    [
      '-D',
      'CHECKOUT=$stage',
      '-D',
      'CLAUDE_SETTINGS=$home/.claude/settings.json',
      '-D',
      'CLAUDE_COMMANDS=$home/.claude/commands',
      '-D',
      'CLAUDE_SKILLS=$home/.claude/skills',
      '-D',
      'CODEX_CONFIG=$home/.codex/config.toml',
      '-D',
      'CODEX_SKILLS=$home/.codex/skills',
      '-p',
      profile,
      '/bin/bash',
      p.join(checkout.path, file),
    ],
    workingDirectory: checkout.path,
    includeParentEnvironment: false,
    environment: {
      'PATH': '/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin',
      'HOME': home,
      'TMPDIR': stage,
      'GIT_CONFIG_NOSYSTEM': '1',
      'GIT_TERMINAL_PROMPT': '0',
      'CI': '1',
      ...secrets,
    },
  );
  final timer = Timer(
    const Duration(seconds: 90),
    () => process.kill(ProcessSignal.sigkill),
  );
  try {
    await process.stdin.close();
    final hashes = await Future.wait([
      sha256.bind(process.stdout).single,
      sha256.bind(process.stderr).single,
    ]).timeout(const Duration(seconds: 95));
    final code = await process.exitCode;
    if (code != 0) throw const _Rejected('Official process returned a failure');
    return {
      'officialExecuted': true,
      'exitCode': code,
      if (secrets.isEmpty) 'outputHash': hashes.first.toString(),
      if (secrets.isEmpty) 'diagnosticHash': hashes.last.toString(),
    };
  } finally {
    timer.cancel();
  }
}
