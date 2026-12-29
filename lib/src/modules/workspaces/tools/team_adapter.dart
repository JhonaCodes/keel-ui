part of 'workspace_tools.dart';

/// Trusted host adapter. Do not run the file directly. The adapter receives
/// the verified snapshot and must implement the team-approved operation.
typedef WorkspaceTeamRunner =
    Future<Object> Function(
      WorkspaceTool tool,
      List<int> snapshot,
      String operationId,
    );

const _teamSources = {
  'team.doctor': ('bin/doctor', 'Diagnose team environment', 'read'),
  'team.update': ('update.sh', 'Update team workspace', 'write'),
  'team.onboarding': (
    'commands/meta-onboarding.md',
    'Read onboarding instructions',
    'read',
  ),
  'team.review': (
    'commands/workflow-review-team-pr.md',
    'Read team review workflow',
    'read',
  ),
};

Future<List<int>?> _snapshot(String root, String file, String? revision) async {
  if (!p.isAbsolute(root)) return null;
  if (revision != null) {
    if (!RegExp(r'^(?:[0-9a-f]{40}|[0-9a-f]{64})$').hasMatch(revision)) {
      return null;
    }
    try {
      return await _commandBytes(root, 'git', [
        'cat-file',
        'blob',
        '$revision:$file',
      ]);
    } on _Rejected {
      return null;
    } on ProcessException {
      return null;
    }
  }
  final source = await _file(root, file);
  if (source == null || await source.length() > 524288) return null;
  return source.readAsBytes();
}

Future<List<WorkspaceTool>> _teamTools(String root, String? revision) async {
  final result = <WorkspaceTool>[];
  for (final entry in _teamSources.entries) {
    final (source, effect, risk) = entry.value;
    final bytes = await _snapshot(root, source, revision);
    if (bytes == null) continue;
    result.add(
      WorkspaceTool(
        entry.key,
        effect,
        origin: 'team',
        risk: risk,
        effect: effect,
        version: sha256.convert(bytes).toString(),
        tags: source,
        parameters: risk == 'write'
            ? const {'operationId': 'operation'}
            : const {},
      ),
    );
  }
  return result;
}

Future<Object> _executeTeam(
  WorkspaceTools tools,
  WorkspaceTool tool,
  Map<String, dynamic> args,
) async {
  final source = _teamSources[tool.id]!.$1;
  final bytes = await _snapshot(tools.teamRoot!, source, tools.teamRevision);
  if (bytes == null || sha256.convert(bytes).toString() != tool.version) {
    throw const _Rejected('Team source changed; verify again');
  }
  if (source.endsWith('.md')) {
    return {'source': source, 'instructions': utf8.decode(bytes)};
  }
  final adapter = tools.teamRunner;
  if (adapter == null ||
      tools.teamApprovals[tool.id] != '${tool.version}:${tool.risk}') {
    if (tool.id == 'team.doctor') {
      // A pinned script can declare exactly which checks and evidence it
      // accepts. No declaration means the local report remains provisional.
      if (!tools._entries.containsKey('environment.doctor')) {
        throw const _Rejected('Local diagnostic unavailable');
      }
      final checks = await _native(tools, 'environment.doctor', {}) as Map;
      final contract = RegExp(
        r'^# keel-equivalent: environment[.]doctor@1 ([a-zA-Z0-9./, _-]+)$',
        multiLine: true,
      ).allMatches(utf8.decode(bytes, allowMalformed: true)).toList();
      final required = contract.length == 1
          ? contract.single[1]!.split(',').map((v) => v.trim()).toSet()
          : <String>{};
      final equivalent =
          tools.teamRevision != null &&
          required.isNotEmpty &&
          required.every(checks.containsKey);
      return {
        'source': source,
        'officialExecuted': false,
        'implementation': 'environment.doctor',
        'equivalent': equivalent,
        'requiresOfficial': !equivalent,
        'localChecks': equivalent
            ? {for (final k in required) k: checks[k]}
            : checks,
      };
    }
    throw const _Rejected(
      'Verified team adapter and version approval required',
    );
  }
  if (tool.risk == 'read') return adapter(tool, bytes, '');
  final store = tools._store;
  if (store == null) throw const _Rejected('Operation journal unavailable');
  final operation = args['operationId'] as String;
  final key = 'workspace_op_${tools._scope}_${tool.id}_$operation';
  await _serialize(() async {
    final existing = await store.get(key);
    if (existing != null) {
      throw _Rejected(
        existing['state'] == 'done'
            ? 'Already performed'
            : 'Reconcile previous operation before retrying',
      );
    }
    await store.put(key, {'state': 'pending', 'version': tool.version});
  });
  try {
    final result = await adapter(tool, bytes, operation);
    await store.put(key, {'state': 'done', 'version': tool.version});
    return result;
  } on Object {
    throw const _Rejected('Uncertain outcome; reconcile before retrying');
  }
}
