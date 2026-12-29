import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/workspace_access.dart';
import 'package:keel_ui/src/modules/workspaces/logic_entry.dart';
import 'package:keel_ui/src/modules/workspaces/registry.dart';
import 'package:keel_ui/src/modules/workspaces/runtime.dart';
import 'runtime_test.dart' show Memory;

void main() {
  late Directory d;
  late Memory db;
  late WorkspaceRuntime service;
  late Project p;
  setUp(() async {
    d = await Directory.systemTemp.createTemp('keel-local-rules');
    db = Memory();
    p = Project(
      id: 'p',
      name: 'app',
      workingDirectory: d.path,
      purpose: 'test',
      createdAt: DateTime(2026),
    );
    service = WorkspaceRuntime(
      Registry(
        db,
        git: (root, args) async => switch (args.first) {
          'remote' => 'https://github.com/other/app.git',
          'status' => '',
          _ => 'a' * 40,
        },
      ),
    );
  });
  tearDown(() async {
    service.registry.dispose();
    await d.delete(recursive: true);
  });
  test(
    'unassigned projects read on selection and refresh conventions before dispatch',
    () async {
      final file = File('${d.path}/AGENTS.md');
      await file.writeAsString('Prefer typed models');
      await Directory('${d.path}/.cursor/rules').create(recursive: true);
      await File(
        '${d.path}/.cursor/rules/mobile.mdc',
      ).writeAsString('Mobile only');
      await File(
        '${d.path}/CLAUDE.md',
      ).writeAsString('api_key=000000000000000000');
      await Link(
        '${d.path}/CONTRIBUTING.md',
      ).create(Platform.resolvedExecutable);
      await service.selected(p);
      final b = await service.binding(p);
      expect(b.space, isNull);
      expect(db.rows['coding_seen_${b.namespace}']!['files'], [
        'AGENTS.md',
        '.cursor/rules/mobile.mdc',
      ]);
      Future<String> prompt() async => (await service.prepare(
        p,
        's',
        'codex',
        'e',
        'implement',
        false,
      )).context;
      expect(await prompt(), contains('Prefer typed models'));
      expect(await prompt(), isNot(contains('Prefer typed models')));
      await file.writeAsString('Add tests');
      expect(await prompt(), contains('Add tests'));
      expect(db.rows.toString(), isNot(contains('Add tests')));
    },
  );
  test('vault, memory, token ledger and cache scope', () async {
    await service.registry.save(
      const Space('team', 'Team', owner: 'other', grants: 'ONLY'),
    );
    await service.prepare(p, 's', 'codex', 'e', 'task', true);
    final a = await service.access(p, 's');
    expect(a!.permits(['ONLY']), isTrue);
    expect(a.permits(['NUI']), isFalse);
    expect(WorkspaceAccess.project(a.memory('p')), 'p');
    WorkspaceMeasurement event(String id, int input) => (
      id: id,
      project: 'p',
      session: 's',
      model: 'm',
      provider: 'codex',
      execution: 'e',
      input: input,
      output: 2,
      cacheRead: 0,
      cacheWrite: 0,
      duration: 10,
      reported: true,
      instruction: 'same work',
    );
    await Future.wait([
      service.usage(event('1', 10)),
      service.usage(event('1', 10)),
      service.usage(event('2', 6)),
    ]);
    final engine = await service.catalog(await service.binding(p));
    expect(engine.metrics['inputTokens'], 16);
    expect(engine.metrics['estimatedSavings'], 4);
    expect(db.rows.toString(), isNot(contains('same work')));
  });
  test(
    'merge checks reject missing reviews, failures and unresolved feedback',
    () {
      final ok = {
        'state': 'OPEN',
        'reviewDecision': 'APPROVED',
        'statusCheckRollup': [
          {'conclusion': 'SUCCESS'},
        ],
        'mergeStateStatus': 'CLEAN',
      };
      final clear = {'pending': 0, 'truncated': false};
      expect(mergeReason(ok, clear), isNull);
      expect(
        mergeReason({...ok, 'reviewDecision': 'CHANGES_REQUESTED'}, clear),
        isNotNull,
      );
      expect(mergeReason(ok, {...clear, 'pending': 1}), isNotNull);
      expect(
        mergeReason({
          ...ok,
          'statusCheckRollup': [
            {'conclusion': 'FAILURE'},
          ],
        }, clear),
        isNotNull,
      );
    },
  );
  test('merge requires the same origin as the checked PR', () {
    const repo = 'nuimarkets/app';
    expect(checkedPr('gh pr merge 4 --repo nuimarkets/other', repo), isNull);
    expect(
      checkedPr('gh pr merge https://github.com/other/r/pull/4', repo),
      isNull,
    );
    expect(checkedPr('gh pr merge 4 -R nuimarkets/app --squash', repo), 4);
    expect(checkedPr('gh pr merge 4 --admin', repo), isNull);
  });
  test('a restored session never inherits a replacement workspace', () async {
    await service.registry.save(
      const Space('team', 'Team', owner: 'other', grants: 'OLD'),
    );
    await service.prepare(p, 's', 'codex', 'e', 'task', true);
    final b = await service.binding(p);
    final a = await service.access(p, 's');
    await service.registry.assign(b, 'personal');
    final restored = await service.restore(p, 's');
    expect(restored!.namespace, a!.namespace);
    expect(restored.online, false);
    expect(restored.secretNames, isEmpty);
    expect(
      (await service.prepare(p, 's', 'codex', 'e', 'task', false)).blocked,
      isNotNull,
    );
  });
  test(
    'pilot profiles keep provider evidence and team policy out of personal projects',
    () async {
      await service.registry.save(
        const Space(
          'nui',
          'NUI',
          owner: 'nuimarkets',
          source: '/nonexistent-workspace-fixture',
        ),
      );
      var origin = 'nuimarkets';
      final pilot = WorkspaceRuntime(
        Registry(
          db,
          git: (root, args) async {
            if (root == d.path)
              return args.first == 'remote'
                  ? 'git@github.com:$origin/app.git'
                  : '';
            return switch (args.first) {
              'remote' => 'git@github.com:nuimarkets/nui-workspace.git',
              'show' => 'team-only',
              _ => 'b' * 40,
            };
          },
        ),
      );
      for (final name in ['nui-app', 'con-app']) {
        final app = Project(
          id: name,
          name: name,
          workingDirectory: d.path,
          purpose: 'pilot',
          createdAt: DateTime(2026),
        );
        for (final provider in ['claude', 'codex']) {
          final session = '$name-$provider';
          final turn = await pilot.prepare(
            app,
            session,
            provider,
            'dev',
            'Check',
            true,
          );
          expect(turn.context, contains('team-only'));
          await pilot.delivered(app.id, session, provider);
          final key = pilot.key(app.id, session);
          final binding = await pilot.binding(app);
          expect((await pilot.access(app, session))!.coveredHooks, isEmpty);
          await pilot.execute(
            binding,
            {'action': 'rules'},
            sessionKey: key,
            row: await db.get(key),
          );
          expect(
            (await pilot.access(app, session))!.coveredHooks,
            contains('nui-agents-base-loader'),
          );
        }
      }
      origin = 'private';
      final personal = await pilot.prepare(
        p,
        'private',
        'codex',
        'dev',
        'Check',
        true,
      );
      expect(personal.context, isNot(contains('team-only')));
      expect(personal.requireGate, false);
      pilot.registry.dispose();
    },
  );
  testWidgets('main entry permits choosing a project without any workspace', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LogicEntry(service: service, projects: [p]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose project'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('# app'), findsWidgets);
  });
}
