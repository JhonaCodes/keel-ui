import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:keel_core/core/store/keel_store.dart';

typedef Json = Map<String, dynamic>;
String digest(String value) => sha256.convert(utf8.encode(value)).toString();
String? githubRepo(String url) {
  final m = RegExp(
    r'^(?:https://github\.com/|git@github\.com:|ssh://git@github\.com/)([a-z0-9-]+)/([a-z0-9_.-]+)/?$',
  ).firstMatch(url.trim().toLowerCase());
  if (m == null) return null;
  final name = m[2]!.replaceFirst(RegExp(r'\.git$'), '');
  return name.isEmpty || name == '.' || name == '..' ? null : '${m[1]}/$name';
}

Future<String> gitRead(String root, List<String> args) async {
  final p = await Process.start(
    'git',
    [
      '-c',
      'core.hooksPath=/dev/null',
      '-c',
      'fetch.recurseSubmodules=false',
      ...args,
    ],
    workingDirectory: root,
    environment: {
      'GIT_TERMINAL_PROMPT': '0',
      'GIT_NO_REPLACE_OBJECTS': '1',
      'GIT_SSH_COMMAND': 'ssh -o BatchMode=yes -o ConnectTimeout=6',
    },
  );
  await p.stdin.close();
  final out = p.stdout.transform(utf8.decoder).join();
  unawaited(p.stderr.drain<void>());
  final code = await p.exitCode.timeout(
    const Duration(seconds: 15),
    onTimeout: () {
      p.kill(ProcessSignal.sigkill);
      return -1;
    },
  );
  final value = await out;
  if (code != 0) throw const FileSystemException('Git unavailable');
  return value.trimRight();
}

class Space {
  const Space(
    this.id,
    this.name, {
    this.owner = '',
    this.source = '',
    this.rules = '',
    this.network = false,
    this.providers = '',
    this.grants = '',
    this.enableTools = true,
    this.enableMap = true,
    this.knowledge = '',
  });
  final String id, name, owner, source, rules, providers, knowledge;
  final String grants;
  final bool network, enableTools, enableMap;
  bool get nui => id == 'nui';
  Json get json => {
    'id': id,
    'name': name,
    'owner': owner,
    'source': source,
    'rules': rules,
    'providers': providers,
    'grants': grants,
    'enableTools': enableTools,
    'enableMap': enableMap,
    'network': network,
    'knowledge': knowledge,
  };
  factory Space.read(Json j) => Space(
    j['id'],
    j['name'],
    owner: j['owner'],
    source: j['source'],
    rules: j['rules'],
    network: j['network'],
    providers: j['providers'],
    grants: j['grants'] ?? '',
    enableTools: j['enableTools'] ?? true,
    enableMap: j['enableMap'] ?? true,
    knowledge: j['knowledge'] ?? '',
  );
}

class Binding {
  Binding(
    this.project,
    this.root,
    this.repo,
    this.space,
    this.manual,
    this.identity,
  );
  final String project, root, identity;
  final Space? space;
  final String? repo;
  final bool manual;
  Space get effectiveSpace => space ?? Space('local-$project', 'Local');
  String get namespace =>
      digest(jsonEncode([effectiveSpace.id, project, identity]));
  String get scope => digest(jsonEncode([space?.json, project, identity]));
}

class Registry {
  Registry(this.db, {this.git = gitRead});
  final KeelStore db;
  final Future<String> Function(String, List<String>) git;
  static const prefix = 'spaces_v1_';
  Future<List<Space>> spaces() async {
    final rows = await db.getAllWithPrefix(prefix);
    return <String, Space>{
      'nui': const Space(
        'nui',
        'NUI Markets',
        owner: 'nuimarkets',
        source: '/Volumes/Data/NUI/NuiMarkets/nui-workspace',
      ),
      'personal': const Space('personal', 'Personal'),
      'kiwio': const Space('kiwio', 'Kiwio'),
      'aulamas': const Space('aulamas', 'AulaMás'),
      for (final row in rows) row['id']: Space.read(row),
    }.values.toList();
  }

  Future<void> save(Space s) async {
    if (s.name.trim().isEmpty ||
        (s.owner.isNotEmpty && !RegExp(r'^[a-z0-9-]+$').hasMatch(s.owner)) ||
        (s.nui && s.owner != 'nuimarkets') ||
        (!s.nui && s.owner == 'nuimarkets')) {
      throw const FormatException('Invalid workspace');
    }
    await db.put('$prefix${s.id}', s.json);
  }

  Future<Binding> resolve(String id, String root) async {
    final all = await spaces();
    String? remote;
    var canonical = Directory(root).absolute.path;
    try {
      canonical = await Directory(root).resolveSymbolicLinks();
      await git(root, ['rev-parse', '--show-toplevel']);
      remote = await git(root, ['remote', 'get-url', 'origin']);
    } catch (_) {}
    final repo = githubRepo(remote ?? '');
    final key = digest(jsonEncode([canonical, repo ?? remote]));
    final pin = await db.get('space_pin_$id');
    final manual = pin != null && pin['identity'] == key;
    final matches = all.where(
      (s) => s.owner.isNotEmpty && s.owner == repo?.split('/').first,
    );
    final auto = matches.length == 1 ? matches.single : null;
    final space = manual
        ? all.where((s) => s.id == pin['id']).firstOrNull
        : auto;
    return Binding(id, canonical, repo, space, manual, key);
  }

  Future<void> assign(Binding b, String? id) async {
    if (id == null) {
      await db.delete('space_pin_${b.project}');
      return;
    }
    await db.put('space_pin_${b.project}', {'identity': b.identity, 'id': id});
  }

  String cacheKey(Space s) => 'team_v1_${digest(s.source)}';
  final _pending = <String, Future<Json?>>{};
  final _retry = <String, Timer>{};
  final _delay = <String, int>{};
  Future<Json?> sync(Space s, {bool force = false}) async {
    if (!s.nui) return null;
    final k = cacheKey(s);
    final last = await db.get(k);
    if (!force &&
        last != null &&
        DateTime.now().difference(DateTime.parse(last['checked'])).inSeconds <
            120) {
      return last;
    }
    return _pending[k] ??= _fetch(s, k, last).whenComplete(() {
      _pending.remove(k);
    });
  }

  Future<Json> _fetch(Space s, String k, Json? last) async {
    final now = DateTime.now().toUtc().toIso8601String();
    _retry.remove(k)?.cancel();
    try {
      Future<String> read(List<String> args) => git(s.source, args);
      final remote = await read(['remote', 'get-url', 'origin']);
      if (githubRepo(remote) != 'nuimarkets/nui-workspace') {
        throw const FormatException();
      }
      await read([
        'fetch',
        '--quiet',
        '--no-tags',
        'origin',
        '--no-write-fetch-head',
        '+refs/heads/master:refs/keel/workspaces/nui',
      ]);
      final rev = await read([
        'rev-parse',
        '--verify',
        'refs/keel/workspaces/nui^{commit}',
      ]);
      if (!RegExp(r'^[0-9a-f]{40,64}$').hasMatch(rev)) {
        throw const FormatException();
      }
      final data = <String, dynamic>{
        'revision': rev,
        'date': now,
        'checked': now,
        'online': true,
      };
      for (final file in ['AGENTS.base.md', 'docs/INDEX.md']) {
        final value = await read(['show', '$rev:$file']);
        if (value.trim().isEmpty || value.length > 1000000) {
          throw const FormatException();
        }
        data[file] = value;
        data['hash_$file'] = await read(['rev-parse', '$rev:$file']);
      }
      if (last?['revision'] != null) {
        data['previous'] = last!['revision'] == rev
            ? last['previous']
            : last['AGENTS.base.md'];
      }
      await db.put(k, data);
      _delay.remove(k);
      return data;
    } catch (_) {
      final data = <String, dynamic>{...?last, 'online': false, 'checked': now};
      await db.put(k, data);
      final delay = ((_delay[k] ?? 15) * 2).clamp(30, 1800);
      _delay[k] = delay;
      _retry[k] = Timer(Duration(seconds: delay), () async {
        if ((await spaces()).any((a) => a.nui && a.source == s.source)) {
          await sync(s, force: true);
        }
      });
      return data;
    }
  }

  void dispose() {
    for (final t in _retry.values) {
      t.cancel();
    }
  }
}
