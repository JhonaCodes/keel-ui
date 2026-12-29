import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/src/modules/workspaces/panel.dart';
import 'package:keel_ui/src/modules/workspaces/registry.dart';
import 'package:keel_ui/src/modules/workspaces/runtime.dart';

class Memory implements KeelStore {
  final rows = <String, Json>{};
  @override
  Future<Json?> get(String key) async => rows[key];
  @override
  Future<void> put(String key, Json data) async {
    rows[key] = data;
  }

  @override
  Future<void> delete(String key) async {
    rows.remove(key);
  }

  @override
  Future<List<Json>> getAllWithPrefix(String prefix) async => [
    for (final e in rows.entries)
      if (e.key.startsWith(prefix)) e.value,
  ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late Registry r;
  late Memory db;
  late WorkspaceRuntime runtime;
  late bool offline;
  late String origin;
  final project = Project(
    id: 'app',
    name: 'app',
    workingDirectory: Directory.current.path,
    purpose: 'test',
    createdAt: DateTime(2025),
  );
  setUp(() {
    offline = false;
    origin = 'git@github.com:NuiMarkets/app.git';
    db = Memory();
    r = Registry(
      db,
      git: (root, args) async {
        if (root == project.workingDirectory) return origin;
        if (offline) throw const FileSystemException();
        if (args.first == 'remote')
          return 'https://github.com/nuimarkets/nui-workspace.git';
        if (args.first == 'show')
          return args.last.endsWith('md') ? 'official' : '';
        return 'a' * 40;
      },
    );
    runtime = WorkspaceRuntime(r);
  });
  tearDown(() => r.dispose());
  test('origin, fork, manual override, reassign, worktree', () async {
    expect(githubRepo('https://github.com.evil/nuimarkets/app'), isNull);
    expect(
      githubRepo('ssh://git@github.com/NuiMarkets/app.git'),
      'nuimarkets/app',
    );
    final b = await runtime.binding(project);
    expect(b.space!.id, 'nui');
    await r.assign(b, 'personal');
    expect((await runtime.binding(project)).space!.id, 'personal');
    origin = 'git@github.com:fork/app.git';
    expect((await runtime.binding(project)).space, isNull);
    await r.save(const Space('team', 'Team', owner: 'fork'));
    expect((await runtime.binding(project)).space!.id, 'team');
    expect(db.rows.keys.any((k) => k.startsWith('team_v1_')), isFalse);
  });
  test(
    'first offline wait, retry, local fallback, verified read, publication gate',
    () async {
      await r.save(
        const Space(
          'nui',
          'NUI',
          owner: 'nuimarkets',
          source: '/nonexistent-test-team',
        ),
      );
      final s = (await runtime.binding(project)).space!;
      Future<({String context, String? blocked, bool requireGate})> turn() =>
          runtime.prepare(project, 'x', 'claude', 'member', 'git status', true);
      offline = true;
      expect((await turn()).blocked, isNotNull);
      offline = false;
      await r.sync(s, force: true);
      final managed = await turn();
      expect(managed.context, contains('official'));
      expect(managed.requireGate, isTrue);
      expect(WorkspaceRuntime.external('Bash', 'gh api -XPOST'), isTrue);
      expect(WorkspaceRuntime.external('Bash', 'curl -d value'), isTrue);
      final k = runtime.key('app', 'x');
      expect(db.rows[k]!['read'], isNull);
      await runtime.execute(
        await runtime.binding(project),
        {'action': 'rules'},
        sessionKey: k,
        row: db.rows[k],
      );
      expect(db.rows[k]!['read'], isNotNull);
      expect(
        (await runtime.gate(project, 'x', 'Bash', 'git push')).review,
        isTrue,
      );
      offline = true;
      expect(
        (await runtime.gate(project, 'x', 'Bash', 'git push')).blocked,
        isNotNull,
      );
      expect((await turn()).context, contains('Offline'));
      expect(
        (await runtime.gate(project, 'x', 'Bash', 'flutter test')).blocked,
        isNull,
      );
      origin = 'git@github.com:fork/app';
      expect(
        (await runtime.gate(project, 'x', 'Read', 'foo')).blocked,
        isNotNull,
      );
      expect((await turn()).blocked, isNotNull);
    },
  );
  test('real local git worktree detection without network', () async {
    final d = await Directory.systemTemp.createTemp('ws-test');
    try {
      await gitRead(d.path, ['init', '-q']);
      await gitRead(d.path, [
        'remote',
        'add',
        'origin',
        'git@github.com:nuimarkets/sample.git',
      ]);
      await gitRead(d.path, [
        '-c',
        'user.name=Test',
        '-c',
        'user.email=t@example.org',
        'commit',
        '--allow-empty',
        '-m',
        'test',
      ]);
      await gitRead(d.path, ['worktree', 'add', '--detach', 'wt']);
      final actual = Registry(db);
      final a = await actual.resolve('a', d.path);
      final b = await actual.resolve('b', '${d.path}/wt');
      expect(a.space!.id, b.space!.id);
      expect(a.identity, isNot(b.identity));
    } finally {
      await d.delete(recursive: true);
    }
  });
  testWidgets('compact layout, create in place, no project', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: WorkspacesScreen(projects: const [], runtime: runtime),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Workspaces'), findsOneWidget);
    await tester.ensureVisible(find.text('New workspace'));
    await tester.tap(find.text('New workspace'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
