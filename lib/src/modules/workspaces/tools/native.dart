part of 'workspace_tools.dart';

const _nativeTools = [
  WorkspaceTool(
    'git.status',
    'List changed files and branch',
    tags: 'estado archivos rama cambios git',
  ),
  WorkspaceTool(
    'git.diff_summary',
    'Summarize tracked changes against HEAD',
    tags: 'diferencias cambios resumen archivos git',
  ),
  WorkspaceTool(
    'docs.index',
    'Read docs/INDEX.md',
    tags: 'índice documentación documentos guía docs',
  ),
  WorkspaceTool(
    'environment.doctor',
    'Check local project structure',
    tags: 'diagnóstico entorno local configuración',
  ),
  WorkspaceTool(
    'github.review_threads',
    'Read pull request review threads',
    tags: 'comentarios revisiones pendientes github',
    parameters: {'pr': 'pr_number'},
    risk: 'network',
    effect: 'Read GitHub review metadata',
  ),
  WorkspaceTool(
    'github.pr_status',
    'Check pull request approval and CI',
    tags: 'aprobación estado revisión github',
    parameters: {'pr': 'pr_number'},
    risk: 'network',
    effect: 'Read GitHub pull request metadata',
  ),
  WorkspaceTool(
    'catalog.compose',
    'Build and run a reusable text tool. Start lines or words, transform with trim, lower, nonempty, distinct, sort, reverse. Finish count, top, frequencies, lengths or join.',
    tags: 'componer crear herramienta texto conteo agrupar ordenar',
    parameters: {'steps': 'steps', 'text': 'text'},
    risk: 'local',
    effect: 'Save only validated generic steps, never the input',
  ),
  WorkspaceTool(
    'catalog.generate',
    'Create tests.summary or lines.unique from a verified recipe',
    tags: 'generar herramienta pruebas resumen duplicados',
    parameters: {'kind': 'recipe'},
    risk: 'local',
    effect: 'Save generic recipe to local catalog',
  ),
];

Future<String> _command(String cwd, String name, List<String> args) async =>
    utf8
        .decode(await _commandBytes(cwd, name, args), allowMalformed: true)
        .trimRight();

Future<List<int>> _commandBytes(
  String cwd,
  String name,
  List<String> args,
) async {
  final process = await Process.start(
    name,
    args,
    workingDirectory: cwd,
    environment: {
      'GIT_TERMINAL_PROMPT': '0',
      'GIT_OPTIONAL_LOCKS': '0',
      'GIT_CONFIG_NOSYSTEM': '1',
      'GIT_NO_REPLACE_OBJECTS': '1',
      'GIT_NO_LAZY_FETCH': '1',
      'GH_PROMPT_DISABLED': '1',
      'GH_HOST': 'github.com',
    },
  );
  final timer = Timer(
    const Duration(seconds: 20),
    () => process.kill(ProcessSignal.sigkill),
  );
  try {
    await process.stdin.close();
    final output = BytesBuilder(copy: false);
    var exceeded = false;
    await Future.wait([
      process.stderr.drain<void>(),
      process.stdout.forEach((chunk) {
        if (output.length + chunk.length > 131072) {
          exceeded = true;
          process.kill(ProcessSignal.sigkill);
        } else {
          output.add(chunk);
        }
      }),
    ]);
    if (exceeded) throw const _Rejected('Output too large');
    if (await process.exitCode != 0) {
      throw const _Rejected(
        'Command failed. Check repository and authentication.',
      );
    }
    return output.takeBytes();
  } finally {
    timer.cancel();
  }
}

Future<File?> _file(String root, String path) async {
  final file = File(p.join(root, path));
  if (!await file.exists()) return null;
  final base = await Directory(root).resolveSymbolicLinks();
  if (await file.resolveSymbolicLinks() != p.join(base, path)) return null;
  return file;
}

Future<Object> _native(
  WorkspaceTools tools,
  String id,
  Map<String, dynamic> args,
) async {
  final root = await Directory(tools.root).resolveSymbolicLinks();
  if (id == 'docs.index') {
    final file = await _file(root, 'docs/INDEX.md');
    if (file == null) throw const _Rejected('No local documentation index');
    if (await file.length() > 65536) throw const _Rejected('Index too large');
    return file.readAsString();
  }
  if (id == 'environment.doctor') {
    return {
      'git':
          await FileSystemEntity.type(
            p.join(root, '.git'),
            followLinks: false,
          ) !=
          FileSystemEntityType.notFound,
      for (final key in [
        'docs/INDEX.md',
        'AGENTS.md',
        'pubspec.yaml',
        'Cargo.toml',
        'package.json',
      ])
        key: await _file(root, key) != null,
    };
  }
  Future<String> git(List<String> flags) => _command(root, 'git', [
    '-c',
    'core.fsmonitor=false',
    '-c',
    'core.hooksPath=/dev/null',
    ...flags,
  ]);
  if (await git(['rev-parse', '--show-toplevel']) != root) {
    throw const _Rejected('Project root must match repository');
  }
  if (id == 'git.status') {
    return git([
      'status',
      '--ignore-submodules=all',
      '--porcelain=v1',
      '--branch',
    ]);
  }
  if (id == 'git.diff_summary') {
    return git([
      'diff',
      '--no-ext-diff',
      '--no-textconv',
      '--ignore-submodules=all',
      '--stat',
      'HEAD',
      '--',
    ]);
  }
  if (!tools.allowNetwork || !id.startsWith('github.')) {
    throw const _Rejected('Unavailable tool');
  }
  final remote = await git([
    'config',
    '--local',
    '--no-includes',
    '--get',
    'remote.origin.url',
  ]);
  final match = RegExp(
    r'^(?:https://github\.com/|git@github\.com:|ssh://git@github\.com/)([A-Za-z0-9][A-Za-z0-9-]*)/([A-Za-z0-9_][A-Za-z0-9._-]*?)(?:\.git)?/?$',
  ).firstMatch(remote);
  if (match == null) throw const _Rejected('Unsupported GitHub origin');
  final repo = '${match[1]}/${match[2]}';
  if (tools.expectedRepository != null &&
      repo.toLowerCase() != tools.expectedRepository!.toLowerCase()) {
    throw const _Rejected('Repository mismatch');
  }
  final pr = args['pr'].toString();
  if (id == 'github.pr_status') {
    return jsonDecode(
      await _command(root, 'gh', [
        'pr',
        'view',
        pr,
        '--repo',
        'github.com/$repo',
        '--json',
        'number,state,reviewDecision,mergeStateStatus,statusCheckRollup',
      ]),
    );
  }
  const query =
      r'query($owner:String!,$repo:String!,$number:Int!,$cursor:String){repository(owner:$owner,name:$repo){pullRequest(number:$number){reviewThreads(first:100,after:$cursor){pageInfo{hasNextPage endCursor} nodes{id isResolved isOutdated path line}}}}}';
  final unresolved = <Object>[];
  var scanned = 0;
  String? cursor;
  for (var page = 0; page < 10; page++) {
    final payload = jsonDecode(
      await _command(root, 'gh', [
        'api',
        '--hostname',
        'github.com',
        'graphql',
        '-f',
        'query=$query',
        '-f',
        'owner=${match[1]}',
        '-f',
        'repo=${match[2]}',
        '-F',
        'number=$pr',
        if (cursor != null) ...['-f', 'cursor=$cursor'],
      ]),
    );
    if (payload['errors'] != null ||
        payload['data']?['repository']?['pullRequest'] == null) {
      throw const _Rejected('Review threads unavailable');
    }
    final threads =
        payload['data']['repository']['pullRequest']['reviewThreads'];
    for (final node in threads['nodes'] as List) {
      if (node['isResolved'] is! bool) {
        throw const _Rejected('Incomplete review metadata');
      }
      scanned++;
      if (!node['isResolved']) unresolved.add(node);
    }
    if (threads['pageInfo']['hasNextPage'] == false) {
      return {
        'scanned': scanned,
        'pending': unresolved.length,
        'unresolved': unresolved.take(50).toList(),
        'truncated': unresolved.length > 50,
      };
    }
    final next = threads['pageInfo']['endCursor'] as String?;
    if (next == null || next == cursor) break;
    cursor = next;
  }
  throw const _Rejected('Review thread list incomplete');
}
