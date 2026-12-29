import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/modules/workspaces/tools/workspace_tools.dart';

class _Store implements KeelStore {
  final data = <String, Map<String, dynamic>>{};
  @override
  Future<Map<String, dynamic>?> get(String key) async => data[key];
  @override
  Future<void> put(String key, Map<String, dynamic> value) async {
    data[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late _Store store;
  late Directory root;
  WorkspaceTools create({
    String workspace = 'org',
    Set<String>? allowed,
    bool network = false,
    String? team,
    WorkspaceTeamRunner? runner,
    Map<String, String> approvals = const {},
  }) => WorkspaceTools(
    root: root.path,
    workspaceId: workspace,
    projectId: 'project',
    store: store,
    allowed: allowed,
    allowNetwork: network,
    expectedRepository: 'org/project',
    teamRoot: team,
    teamRunner: runner,
    teamApprovals: approvals,
  );
  setUp(() async {
    store = _Store();
    root = await Directory.systemTemp.createTemp('keel-tools');
  });
  tearDown(() async {
    await root.delete(recursive: true);
  });

  test('only authorized entries are ranked, described or executed', () async {
    final tools = create(
      allowed: {'git.status', 'github.pr_status', 'catalog.generate'},
    );
    await tools.load();
    expect(tools.search('archivos git').single.id, 'git.status');
    expect(tools.describe('github.pr_status'), isNull);
    expect(tools.search('github'), isEmpty);
    expect((await tools.run('github.pr_status', {'pr': 1}))['ok'], false);
    expect(
      (await tools.run('catalog.generate', {'kind': 'lines.unique'}))['ok'],
      false,
    );
    expect((await tools.run('tests.summary', {'output': 'hi'}))['ok'], false);
    expect(tools.search('unlikely'), isEmpty);
  });

  test('brief discovery stays bounded in a large catalog', () {
    final list = List.generate(
      2000,
      (i) => WorkspaceTool('test.$i', 'Git status tool $i'),
    );
    final ranked = WorkspaceTool.rank(list, 'git status');
    final candidates = [
      const WorkspaceTool('github.review_threads', 'review threads'),
      const WorkspaceTool('github.pr_status', 'review status'),
      ...list,
    ];
    List<Map<String, String>> suggest(int size) => WorkspaceTool.rank(
      candidates.take(size),
      'github review',
    ).map((v) => v.brief).toList();
    expect(suggest(20), suggest(2000));
    expect(ranked, hasLength(3));
    expect(ranked.first.brief.keys, unorderedEquals(['id', 'description']));
    expect(WorkspaceTool.rank(list, 'test.88').first.id, 'test.88');
  });

  test('native reads are scoped, typed, offline and model-free', () async {
    final tools = create(network: true);
    Future<void> git(List<String> args) async {
      final result = await Process.run(
        'git',
        args,
        workingDirectory: root.path,
      );
      expect(result.exitCode, 0, reason: result.stderr.toString());
    }

    await git(['init', '-q']);
    await git(['remote', 'add', 'origin', 'git@github.com:other/repo.git']);
    final file = File('${root.path}/docs/INDEX.md');
    await file.create(recursive: true);
    await file.writeAsString('test index');
    expect((await tools.run('docs.index', {}))['result'], 'test index');
    expect((await tools.run('git.status', {}))['result'], contains('docs/'));
    expect(
      (await tools.run('github.pr_status', {'pr': 1}))['error'],
      'Repository mismatch',
    );
    expect(
      (await tools.run('github.review_threads', {'pr': '1;'}))['error'],
      'Invalid pr',
    );
    expect((await tools.run('docs.index', {'path': '..'}))['ok'], false);
    expect(tools.metrics['modelCalls'], 0);
    expect(tools.metrics['errors'], 3);
    expect(tools.metrics['estimatedSavings'], isNull);
    await file.delete();
    await Link(file.path).create('${root.path}/.git/config');
    expect((await tools.run('docs.index', {}))['ok'], false);
  });

  test(
    'generic generation, immutable validation and workspace metrics',
    () async {
      final tools = create();
      final parsed = await tools.run('tests.summary', {
        'output': 'private_fixture\n+3 ~1 -2: Some tests failed.',
      });
      expect(parsed['result'], {'passed': 3, 'failed': 2, 'skipped': 1});
      final result = await tools.run('tests.summary', {
        'output': 'test result: ok. 2 passed; 0 failed; 0 ignored',
      });
      expect(result['result']['passed'], 2);
      expect(tools.metrics['reuses'], 1);
      expect(
        (await tools.run('catalog.generate', {'kind': 'arbitrary'}))['ok'],
        false,
      );
      expect(
        (await tools.run('catalog.generate', {'kind': 'lines.unique'}))['ok'],
        true,
      );
      expect(store.data.toString(), isNot(contains('private_fixture')));
      final next = create(workspace: 'personal');
      await next.load();
      expect(next.metrics['runs'], 0);
      expect(next.describe('tests.summary')!['origin'], 'generated');
      expect(
        (await next.run('lines.unique', {'text': 'aa\naa\nbb'}))['result'],
        {'total': 3, 'unique': 2},
      );
      store.data.values.firstWhere(
        (e) => e['id'] == 'tests.summary',
      )['description'] = 'invalid';
      final reload = create();
      await reload.load();
      expect(reload.describe('tests.summary'), isNull);
      expect(
        (await reload.run('catalog.generate', {'kind': 'tests.summary'}))['ok'],
        false,
      );
    },
  );

  test(
    'team adapter verifies fingerprint and never retries uncertain effects',
    () async {
      final update = File('${root.path}/update.sh');
      await update.writeAsString('fixture');
      final doctor = File('${root.path}/bin/doctor');
      await doctor.create(recursive: true);
      final local = create(team: root.path);
      expect(
        (await local.run('team.doctor', {}))['result']['officialExecuted'],
        false,
      );
      final args = {'operationId': 'attempt_1'};
      expect((await local.run('team.update', args))['ok'], false);
      final version = local.describe('team.update')!['version'];
      var count = 0;
      final trusted = create(
        team: root.path,
        approvals: {'team.update': '$version:write'},
        runner: (tool, snapshot, operation) async {
          count++;
          throw StateError('lost');
        },
      );
      expect(
        (await trusted.run('team.update', args))['error'],
        contains('Uncertain'),
      );
      expect(
        (await trusted.run('team.update', args))['error'],
        contains('Reconcile'),
      );
      await update.writeAsString('modified');
      expect(
        (await trusted.run('team.update', {
          'operationId': 'attempt_2',
        }))['error'],
        contains('changed'),
      );
      expect(count, 1);
      final personal = create(workspace: 'personal');
      await personal.load();
      expect(personal.describe('team.update'), isNull);
    },
  );

  test('verified team revision ignores working tree edits', () async {
    Future<String> git(List<String> args) async {
      final result = await Process.run(
        'git',
        args,
        workingDirectory: root.path,
      );
      expect(result.exitCode, 0, reason: result.stderr.toString());
      return result.stdout.toString().trim();
    }

    await git(['init', '-q']);
    final file = File('${root.path}/commands/meta-onboarding.md');
    await file.create(recursive: true);
    await file.writeAsString('verified');
    final doctor = File('${root.path}/bin/doctor');
    await doctor.create(recursive: true);
    await doctor.writeAsString(
      '# keel-equivalent: environment.doctor@1 git,AGENTS.md\n',
    );
    await git(['add', 'commands/meta-onboarding.md', 'bin/doctor']);
    await git([
      '-c',
      'user.name=test',
      '-c',
      'user.email=test@example.invalid',
      '-c',
      'core.hooksPath=/dev/null',
      'commit',
      '--no-gpg-sign',
      '-m',
      'fixture',
    ]);
    final revision = await git(['rev-parse', 'HEAD']);
    await file.writeAsString('other');
    final tools = WorkspaceTools(
      root: root.path,
      workspaceId: 'team',
      projectId: 'project',
      teamRoot: root.path,
      teamRevision: revision,
      store: store,
    );
    expect(
      (await tools.run('team.onboarding', {}))['result']['instructions'],
      'verified',
    );
    final report = await tools.run('team.doctor', {});
    expect(report['result']['localChecks'], {'git': true, 'AGENTS.md': false});
    expect(report['result']['equivalent'], true);
    expect(tools.evidence.first['reason'], 'native-equivalent');
    expect(tools.evidence.first['revision'], revision);
  });

  test(
    'restore previous recipe when newest contract has private dependencies',
    () async {
      final tools = create();
      expect(await tools.activateRecipe('tests.summary', '1'), true);
      expect(await tools.activateRecipe('tests.summary', '2'), true);
      expect(await tools.activateRecipe('tests.summary', '3'), false);
      store.data.values.firstWhere(
        (v) => v['id'] == 'tests.summary' && v['version'] == '2',
      )['dependency'] = 'private';
      final next = create();
      await next.load();
      expect(next.describe('tests.summary')!['version'], '1');
      expect(
        (await next.run('tests.summary', {
          'output': '+4: All tests passed!',
        }))['ok'],
        true,
      );
    },
  );

  test(
    'token savings require comparable samples and include generation',
    () async {
      WorkspaceToolSample sample(
        int count, {
        String revision = 'r1',
        int cost = 0,
      }) => WorkspaceToolSample(
        task: 'private task',
        model: 'model',
        revision: revision,
        cache: 'warm',
        inputTokens: count,
        outputTokens: 3,
        toolTokens: 1,
        modelCalls: 1,
        generationTokens: cost,
      );
      final tools = create();
      await tools.recordUsage(sample(10, cost: 5), baseline: sample(30));
      expect(tools.metrics['estimatedSavings'], 15);
      await tools.recordUsage(sample(10), baseline: sample(30, revision: 'r2'));
      expect(tools.metrics['estimatedSavings'], isNull);
      await tools.run('lines.unique', {'text': 'private argument'});
      final next = create();
      await next.load();
      expect(next.evidence.single['reason'], 'generated');
      expect(next.metrics['inputTokens'], 20);
      expect(store.data.toString(), isNot(contains('private')));
    },
  );

  test(
    'composition validates before registration and never stores arguments',
    () async {
      final a = create();
      final args = {
        'steps': ['lines', 'trim', 'trim', 'distinct', 'count'],
        'text': 'private\n private \nexample',
      };
      final first = await a.run('catalog.compose', args);
      expect(first['result'], {'count': 2});
      expect(first['tool'], 'pipeline.lines.trim.distinct.count');
      expect(
        (await a.run('catalog.compose', {
          'steps': ['words', 'lower', 'frequencies'],
          'text': 'ONE Two TWO',
        }))['result'],
        {'two': 2, 'one': 1},
      );
      expect(
        (await a.run('catalog.compose', {
          'steps': ['words', 'shell', 'count'],
          'text': 'no',
        }))['ok'],
        false,
      );
      expect(
        (await a.run('catalog.compose', {
          'steps': ['words', 'count', 'lower'],
          'text': 'no',
        }))['ok'],
        false,
      );
      expect(
        (await a.run('catalog.compose', {...args, 'config': 'my-org'}))['ok'],
        false,
      );
      expect(store.data.toString(), isNot(contains('private')));
      final next = create(workspace: 'other');
      await next.load();
      expect((await next.run(first['tool'], {'text': 'foo\nfoo'}))['result'], {
        'count': 1,
      });
      expect(await next.removeComposition(first['tool']), true);
      final after = create();
      await after.load();
      expect(after.describe(first['tool']), isNull);
      expect(after.describe('pipeline.words.lower.frequencies'), isNotNull);
    },
  );
  test(
    'team official revision, approval, revocation, isolation and effect drift',
    () async {
      Future<String> git(List<String> args) async {
        final result = await Process.run('git', [
          '-c',
          'user.name=Test',
          '-c',
          'user.email=fixture@example.invalid',
          ...args,
        ], workingDirectory: root.path);
        expect(result.exitCode, 0, reason: result.stderr.toString());
        return result.stdout.toString().trim();
      }

      await git(['init', '-q']);
      await git(['remote', 'add', 'origin', 'git@github.com:org/team.git']);
      final script = File('${root.path}/update.sh');
      Future<String> commit(String content) async {
        await script.writeAsString(content);
        await git(['add', 'update.sh']);
        await git(['commit', '-m', 'fixture']);
        final rev = await git(['rev-parse', 'HEAD']);
        await git(['update-ref', 'refs/keel/workspaces/nui', rev]);
        return rev;
      }

      WorkspaceTools build(
        String rev, {
        bool online = true,
        Set<String> names = const {},
        String workspace = 'org',
      }) => WorkspaceTools(
        workspaceId: workspace,
        projectId: 'project',
        root: root.path,
        store: store,
        teamRevision: rev,
        teamOnline: online,
        teamSecretNames: names,
        teamSecrets: () async => {
          'FIXTURE_TOKEN': 'fixture-canary',
          'UNUSED_TOKEN': 'do-not-leak',
        },
        teamRoot: root.path,
        trustedTeamRepository: 'org/team',
      );
      final one = await commit('echo safe');
      final initial = build(one);
      expect((await initial.runOfficial('team.update', 'test'))['ok'], false);
      expect(await initial.approveTeam('team.update'), true);
      expect(initial.teamPolicy('team.update')!['approved'], true);
      expect(
        (await initial.run('team.update', {'operationId': 'test'}))['ok'],
        false,
      );
      await script.writeAsString('exit 22');
      final run = await initial.runOfficial('team.update', 'test');
      expect(run['ok'], true, reason: run.toString());
      expect(run['result']['officialExecuted'], true);
      expect(
        (await initial.runOfficial('team.update', 'test'))['error'],
        contains('Already'),
      );
      expect(
        (await build(
          one,
          online: false,
        ).runOfficial('team.update', 'offline'))['ok'],
        false,
      );
      expect(
        (await build(
          one,
          workspace: 'other',
        ).runOfficial('team.update', 'other'))['ok'],
        false,
      );
      final two = await commit('echo safe-v2');
      final update = build(two);
      await update.load();
      expect(update.teamPolicy('team.update')!['approved'], true);
      expect((await initial.runOfficial('team.update', 'stale'))['ok'], false);
      final three = await commit('echo ~/.claude/settings.json');
      final expanded = build(three);
      await expanded.load();
      expect(expanded.teamPolicy('team.update')!['approved'], false);
      expect(
        expanded.teamPolicy('team.update')!['added'],
        contains('global configuration'),
      );
      expect(await expanded.approveTeam('team.update'), true);
      expect(await expanded.revokeTeam('team.update'), true);
      final four = await commit(
        r'[[ -n "$FIXTURE_TOKEN" ]] || exit 3; echo "$FIXTURE_TOKEN"',
      );
      final denied = build(four);
      expect(await denied.approveTeam('team.update'), false);
      final authorized = build(four, names: {'FIXTURE_TOKEN', 'UNUSED_TOKEN'});
      expect(await authorized.approveTeam('team.update'), true);
      expect(authorized.teamPolicy('team.update')!['requestedNames'], [
        'FIXTURE_TOKEN',
      ]);
      final result = await authorized.runOfficial('team.update', 'four');
      expect(result['ok'], true, reason: result.toString());
      expect(result.toString(), isNot(contains('fixture-canary')));
      expect(result['result'].containsKey('outputHash'), false);
      expect(store.data.toString(), isNot(contains('fixture-canary')));
      final five = await commit(r'echo "$FIXTURE_TOKEN $UNUSED_TOKEN"');
      final more = build(five, names: {'FIXTURE_TOKEN', 'UNUSED_TOKEN'});
      await more.load();
      expect(more.teamPolicy('team.update')!['added'], [
        'secret: UNUSED_TOKEN',
      ]);
      expect((await more.runOfficial('team.update', 'five'))['ok'], false);
      expect(expanded.teamPolicy('team.update')!['approved'], false);
    },
    skip: !Platform.isMacOS,
  );
}
