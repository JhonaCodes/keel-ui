part of 'discovery.dart';

const _gitEnvironment = {
  'GIT_NO_LAZY_FETCH': '1',
  'GIT_OPTIONAL_LOCKS': '0',
  'GIT_TERMINAL_PROMPT': '0',
};

Future<List<int>> _git(
  String root,
  List<String> args, {
  List<int>? input,
  int maxBytes = 16777216,
}) async {
  final job = await Process.start('git', [
    '--no-pager',
    '--no-replace-objects',
    '-C',
    root,
    ...args,
  ], environment: _gitEnvironment);
  final stop = Timer(const Duration(seconds: 30), () => job.kill());
  try {
    final output = BytesBuilder(copy: false);
    final results = await Future.wait<dynamic>([
      job.stderr.drain<void>(),
      job.stdout.forEach((bytes) {
        if (output.length + bytes.length > maxBytes) {
          job.kill();
          throw StateError('Git result too large');
        }
        output.add(bytes);
      }),
      () async {
        if (input != null) job.stdin.add(input);
        await job.stdin.close();
      }(),
      job.exitCode,
    ]);
    if (results.last != 0) {
      throw StateError('Unable to read local Git revision');
    }
    return output.takeBytes();
  } finally {
    stop.cancel();
  }
}

Future<Map<String, String>> _refs(String root) async {
  final refs = utf8.decode(
    await _git(root, [
      'for-each-ref',
      '--format=%(objectname) %(refname)',
      'refs/heads',
      'refs/remotes',
    ]),
  );
  final result = <String, String>{};
  for (final row in const LineSplitter().convert(refs)) {
    final index = row.indexOf(' ');
    if (index <= 0) continue;
    final ref = row.substring(index + 1);
    final name = ref.startsWith('refs/heads/')
        ? ref.substring('refs/heads/'.length)
        : ref.substring('refs/'.length);
    if (!name.endsWith('/HEAD')) result[name] = row.substring(0, index);
  }
  return result;
}

extension LogicBranches on LogicDiscovery {
  Future<List<String>> branches() async =>
      (await _refs(_canonicalRoot)).keys.toList()..sort();

  /// Only read tree and blob objects. No checkout, worktree, filters, or shell.
  Future<LogicGraph> branch(String ref) async {
    final root = _canonicalRoot;
    final scope = _scope;
    final oid = (await _refs(root))[ref];
    if (oid == null ||
        !RegExp(r'^(?:[a-f0-9]{40}|[a-f0-9]{64})$').hasMatch(oid)) {
      throw ArgumentError('Unknown local branch');
    }
    final listing = utf8.decode(
      await _git(root, ['ls-tree', '-rlz', oid, '--', '.']),
    );
    const ignore = {
      'node_modules',
      'build',
      'vendor',
      'target',
      'Pods',
      'dist',
      'coverage',
      'generated',
      'out',
    };
    final files = <String, String>{};
    var total = 0;
    var limited = false;
    final line = RegExp(r'^100[0-7]{3} blob ([0-9a-f]{40,64}) +(\d+)\t(.+)$');
    for (final entry in listing.split('\x00')) {
      final match = line.firstMatch(entry);
      if (match == null) continue;
      final path = match[3]!;
      if (folder.isNotEmpty &&
          !path.startsWith('$folder/') &&
          !(path.startsWith('test/') && path.endsWith('_test.dart')))
        continue;
      if (p.isAbsolute(path) ||
          p.split(path).any((v) => v.startsWith('.') || ignore.contains(v)) ||
          !const {
            '.dart',
            '.ts',
            '.tsx',
            '.js',
            '.jsx',
            '.rs',
          }.contains(p.extension(path)) ||
          path.endsWith('.g.dart') ||
          path.endsWith('.freezed.dart') ||
          path.endsWith('.d.ts') ||
          path.endsWith('.min.js')) {
        continue;
      }
      final size = int.parse(match[2]!);
      if (size > 512 * 1024) {
        limited = true;
        continue;
      }
      if (files.length >= 2000 || total + size > 32 * 1024 * 1024) {
        limited = true;
        break;
      }
      total += size;
      files[path] = match[1]!;
    }
    final blobs = <String, List<int>>{};
    if (files.isNotEmpty) {
      final data = await _git(
        root,
        ['cat-file', '--batch'],
        input: ascii.encode('${files.values.join('\n')}\n'),
        maxBytes: total + files.length * 100,
      );
      var pos = 0;
      for (final file in files.entries) {
        final end = data.indexOf(10, pos);
        final parts = ascii.decode(data.sublist(pos, end)).split(' ');
        if (parts[0] != file.value || parts[1] != 'blob') {
          throw StateError('Invalid Git object');
        }
        final size = int.parse(parts.last);
        pos = end + 1;
        blobs[file.key] = data.sublist(pos, pos + size);
        pos += size + 1;
      }
    }
    final snapshot = await _branchWorker(root, scope, blobs, limited);
    return LogicGraph.fromJson({
      ...snapshot.toJson(),
      'title': ref,
      'commit': oid,
    });
  }

  /// Never present today's source as the code behind an old snapshot.
  Future<String?> source(LogicGraph graph, LogicNode node) async {
    final n = graph.node(node.id);
    if (graph.id != _scope || n == null || n.line == null || n.file.isEmpty) {
      return null;
    }
    final digest = graph.digests[n.file];
    if (digest == null ||
        p.isAbsolute(n.file) ||
        p.split(n.file).contains('..')) {
      return null;
    }
    try {
      List<int> bytes;
      if (graph.commit.isNotEmpty) {
        if (!RegExp(
          r'^(?:[a-f0-9]{40}|[a-f0-9]{64})$',
        ).hasMatch(graph.commit)) {
          return null;
        }
        bytes = await _git(_canonicalRoot, [
          'cat-file',
          'blob',
          '${graph.commit}:./${n.file}',
        ], maxBytes: 512 * 1024);
      } else {
        final f = File(p.join(_canonicalRoot, n.file));
        if (!p.isWithin(_canonicalRoot, await f.resolveSymbolicLinks()) ||
            await f.length() > 512 * 1024) {
          return null;
        }
        bytes = await f.readAsBytes();
      }
      if (sha256.convert(bytes).toString() != digest) return null;
      final lines = const LineSplitter().convert(utf8.decode(bytes));
      return [
        for (var i = 0; i < lines.length; i++)
          if ((i + 1 - n.line!).abs() <= 5) '${i + 1}  ${lines[i]}',
      ].join('\n');
    } on Exception {
      return null;
    }
  }
}

Future<LogicGraph> _branchWorker(
  String root,
  String scope,
  Map<String, List<int>> blobs,
  bool limited,
) => Isolate.run(
  () => _scan(root, scope, {}, blobs: blobs, truncated: limited).$1,
);
