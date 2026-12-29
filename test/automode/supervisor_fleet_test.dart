import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/node_link/node_link.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_core/modules/projects/model/session_usage.dart';
import 'package:keel_core/modules/projects/model/token_usage.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';
import 'package:keel_ui/src/modules/automode/ui/supervisor_screen.dart';

class _Db implements KeelStore {
  final data = <String, SupervisorMap>{};
  SupervisorMap copy(SupervisorMap m) => jsonDecode(jsonEncode(m));
  @override
  Future<SupervisorMap?> get(String key) async =>
      data[key] == null ? null : copy(data[key]!);
  @override
  Future<void> put(String key, SupervisorMap value) async {
    data[key] = copy(value);
  }

  @override
  Future<List<({String key, SupervisorMap data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final e in data.entries)
      if (e.key.startsWith(prefix)) (key: e.key, data: copy(e.value)),
  ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Link implements KeelApiClient, NodeLinkHost {
  @override
  String nodeId = 'desktop';
  int posts = 0;
  SupervisorMap? snapshot;
  @override
  Future<KeelApiAnswer> call(
    String endpoint,
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    if (method != 'GET') posts++;
    return (status: 200, text: jsonEncode(snapshot));
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Computer {
  final db = _Db();
  final link = _Link();
  final stopped = <String>[];
  final opened = <String>[];
  final replies = <String>[];
  final projects = <Project>[
    for (final n in ['api', 'app', 'doc', 'test'])
      Project(
        id: n,
        name: n,
        purpose: '',
        workingDirectory: '/test/$n',
        createdAt: DateTime(2026),
      ),
  ];
  late SupervisorFleet fleet;
  Future<void> connect() async {
    KeelStore.instance = db;
    fleet = SupervisorFleet(_Desktop(this), create: () => _Desktop(this));
    await fleet.attach(link, link);
  }

  void close() => fleet.detach(link);
  void update(String sid, Session Function(Session) f) {
    final i = projects.indexWhere((p) => p.sessions.any((s) => s.id == sid));
    projects[i] = projects[i].copyWith(
      sessions: [for (final s in projects[i].sessions) s.id == sid ? f(s) : s],
    );
  }

  Future<DesktopSupervisor> start(
    String title,
    List<String> ids, {
    int seconds = 900,
    bool auto = true,
    int tokens = 0,
  }) => fleet.start(
    title: title,
    objectives: [goal(title, ids)],
    until: DateTime.now().add(Duration(seconds: seconds)),
    parallel: 9,
    autonomous: auto,
    tokenBudget: tokens,
  );
}

SupervisorGoal goal(String name, List<String> repos) => SupervisorGoal(
  name,
  'Check $name',
  repos,
  [],
  false,
  {},
  workflows: {for (final id in repos) id: 'workflow'},
  delivery: 'pr',
);

class _Desktop extends DesktopSupervisor {
  _Desktop(this.pc);
  final _Computer pc;
  @override
  List<Project> get projects => pc.projects;
  @override
  void boundRetries(String sid) {}
  @override
  Future<String?> startWorkflow(
    String project,
    String workflow,
    String delivery,
    String prompt,
    bool Function() allowed,
  ) async {
    if (!allowed()) return null;
    final id = '$project-${pc.opened.length}';
    pc.opened.add(id);
    final i = projects.indexWhere((p) => p.id == project);
    projects[i] = projects[i].copyWith(
      sessions: [
        ...projects[i].sessions,
        Session(
          id: id,
          title: label,
          createdAt: DateTime.now(),
          isRunning: true,
          supervisedDelivery: delivery,
        ),
      ],
    );
    return id;
  }

  @override
  void cancelSession(String project, String sid) {
    pc.stopped.add(sid);
    pc.update(
      sid,
      (s) => s.copyWith(status: SessionStatus.failed, isRunning: false),
    );
  }

  @override
  void pauseSession(String project, String sid) {
    pc.update(
      sid,
      (s) => s.copyWith(isRunning: false, status: SessionStatus.failed),
    );
  }

  @override
  Future<void> resolve(
    String project,
    Session s,
    String decisionId,
    String answer,
    bool? approve,
    String? reopen,
  ) async {
    pc.replies.add('${s.id}·$decisionId·$approve·$answer');
    pc.update(s.id, (s) => s.copyWith(decisions: []));
  }
}

void main() {
  test(
    'file permission is confined to the verified checkout even through symlinks',
    () {
      final parent = Directory.systemTemp.createTempSync('keel-checkout-');
      try {
        final root = Directory('${parent.path}/checkout')..createSync();
        Link('${root.path}/elsewhere').createSync(parent.path);
        expect(
          SupervisorPolicy.insideCheckout(
            root.path,
            'Crear lib/a.dart\nModificar test/a_test.dart',
          ),
          isTrue,
        );
        expect(
          SupervisorPolicy.insideCheckout(root.path, '../unexpected'),
          isFalse,
        );
        expect(
          SupervisorPolicy.insideCheckout(root.path, 'elsewhere/a'),
          isFalse,
        );
        expect(
          SupervisorPolicy.insideCheckout(
            root.path,
            '${root.path}/.git/config',
          ),
          isFalse,
        );
      } finally {
        parent.deleteSync(recursive: true);
      }
    },
  );
  late _Computer pc;
  setUp(() {
    pc = _Computer();
  });
  tearDown(() {
    KeelStore.instance = null;
  });
  testWidgets(
    'parallel flows in distinct worktrees share a cap and stop by id only',
    (tester) async {
      await pc.connect();
      await pc.fleet.setCapacity(2);
      final a = await pc.start('one', ['api']);
      final b = await pc.start('two', ['api']);
      final c = await pc.start('three', ['doc']);
      await tester.pump();
      expect(a.parallel, 2);
      expect(a.jobs.single['session'], isNot(b.jobs.single['session']));
      expect(pc.opened, ['api-0', 'api-1']);
      expect(c.status, 'queued');
      expect(pc.fleet.used, 2);
      final chat = SupervisorChat(pc.fleet.legacy);
      expect((await chat.command({'action': 'list'}))['total'], 3);
      await expectLater(chat.command({'action': 'cancel'}), throwsStateError);
      await expectLater(
        chat.command({'action': 'pause', 'id': 'wrong'}),
        throwsStateError,
      );
      await expectLater(pc.start('two', ['api']), throwsStateError);
      expect(pc.stopped, isEmpty);
      await chat.command({'action': 'cancel', 'id': a.id});
      await tester.pump(const Duration(seconds: 6));
      expect(pc.stopped, ['api-0']);
      expect(a.status, 'cancelled');
      expect(b.status, 'running');
      expect(c.status, 'running');
      expect(pc.fleet.used, 2);
      expect(pc.link.posts, 0);
      expect((await chat.command({'action': 'history'}))['total'], 1);
      expect(
        (await chat.command({'action': 'history', 'id': a.id}))['events'],
        contains(isA<Map>().having((e) => e['event'], 'event', 'cancelled')),
      );
      pc.close();
    },
  );
  testWidgets(
    'cap is reserved before simultaneous launches and even when appending work',
    (tester) async {
      await pc.connect();
      await pc.fleet.setCapacity(1);
      final runs = await Future.wait([
        pc.start('A', ['api']),
        pc.start('B', ['app']),
      ]);
      await tester.pump();
      final first = runs.singleWhere((r) => r.status == 'running');
      final waiting = runs.singleWhere((r) => r.status == 'queued');
      expect(pc.opened, hasLength(1));
      await waiting.append(goal('Next', ['test']));
      await tester.pump();
      expect(pc.opened, hasLength(1));
      await waiting.stop();
      expect(pc.stopped, isEmpty);
      expect(waiting.jobs.every((j) => j['phase'] == 'stopped'), true);
      expect(first.active, true);
      pc.close();
    },
  );
  testWidgets(
    'restore preserves IDs, history and an existing server-owned job without duplicates',
    (tester) async {
      pc.link.snapshot = {
        'id': 'remote',
        'until': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 900,
        'jobs': [
          {
            'project': 'test',
            'goal': 'existing',
            'phase': 'running',
            'session': 'unrelated',
          },
        ],
      };
      await pc.connect();
      await tester.pump();
      final first = await pc.start('first', ['api']);
      final second = await pc.start('second', ['doc']);
      await tester.pump();
      final old = first.id, current = second.id;
      await first.stop();
      await tester.pump();
      pc.close();
      await pc.connect();
      await tester.pump(const Duration(seconds: 6));
      expect(pc.fleet.runs.singleWhere((r) => r.id == old).status, 'cancelled');
      expect(
        pc.fleet.runs.singleWhere((r) => r.id == current).status,
        'running',
      );
      expect(pc.fleet.active, hasLength(2));
      expect(pc.opened, hasLength(2));
      expect(pc.stopped, ['api-0']);
      expect(pc.link.posts, 0);
      pc.close();
      pc.link.nodeId = 'other';
      pc.link.snapshot = null;
      await pc.connect();
      await tester.pump();
      expect(pc.fleet.runs, isEmpty);
      pc.close();
    },
  );
  testWidgets(
    'deadline stops queued work while a live turn drains, even after restart',
    (tester) async {
      await pc.connect();
      await pc.fleet.setCapacity(1);
      final run = await pc.start('one', ['api', 'doc'], seconds: 3);
      await tester.pump();
      final id = run.id;
      final row = pc.db.data.values.firstWhere((v) => v['window']?['id'] == id);
      // DateTime.now is wall time, simulate restart after the original deadline.
      row['window']['until'] = 1;
      pc.close();
      await pc.connect();
      await tester.pump();
      final resumed = pc.fleet.runs.single;
      expect(resumed.status, 'draining');
      expect(resumed.jobs.last['phase'], 'stopped');
      expect(pc.opened, hasLength(1));
      expect(pc.stopped, isEmpty);
      pc.update(
        'api-0',
        (s) => s.copyWith(isRunning: false, status: SessionStatus.finished),
      );
      await tester.pump(const Duration(seconds: 6));
      expect(resumed.status, 'cutoff');
      expect(pc.stopped, isEmpty);
      expect(pc.opened, hasLength(1));
      pc.close();
    },
  );
  testWidgets(
    'budget prevents additional dispatch but leaves an owned turn intact',
    (tester) async {
      await pc.connect();
      await pc.fleet.setCapacity(1);
      final run = await pc.start('metered', ['api', 'app'], tokens: 100);
      await tester.pump();
      pc.update(
        'api-0',
        (s) => s.copyWith(
          usage: const SessionUsage(tokens: TokenUsage(inputTokens: 105)),
        ),
      );
      await pc.fleet.setCapacity(3);
      await tester.pump();
      expect(run.status, 'budget');
      expect(pc.opened, hasLength(1));
      expect(pc.stopped, isEmpty);
      await run.configure(budget: 200);
      await tester.pump(const Duration(seconds: 6));
      expect(pc.opened, hasLength(2));
      pc.close();
    },
  );
  testWidgets(
    'technical evidence, approvals and business escalation respect the run owner',
    (tester) async {
      await pc.connect();
      final auto = await pc.start('auto', ['api']);
      final manual = await pc.start('manual', ['app'], auto: false);
      await tester.pump();
      void pending(String sid, String text, {String? tool}) => pc.update(
        sid,
        (s) => s.copyWith(
          isRunning: tool != null,
          decisions: [
            SessionDecision(
              id: 'd',
              kind: tool == null
                  ? SessionDecisionKind.question
                  : SessionDecisionKind.permission,
              blocking: tool != null,
              profileId: 'dev',
              workNodeId: 'fix',
              title: 'Request',
              detail: text,
              toolName: tool ?? '',
              toolInput: text,
              createdAt: DateTime.now(),
            ),
          ],
        ),
      );
      pending('api-0', 'Pruebas insuficientes');
      pending('app-1', 'Pruebas insuficientes');
      await tester.pump(const Duration(seconds: 6));
      expect(pc.replies.single, contains('evidencias'));
      expect(manual.status, 'decision');
      pending('api-0', '¿Qué precio debemos cobrar?');
      await tester.pump(const Duration(seconds: 6));
      expect(pc.replies, hasLength(1));
      expect(auto.status, 'decision');
      pending('api-0', 'git status', tool: 'Bash');
      await tester.pump(const Duration(seconds: 6));
      expect(pc.replies.last, contains('true·allow'));
      pending('api-0', 'git push --force', tool: 'Bash');
      await tester.pump(const Duration(seconds: 6));
      expect(pc.replies.last, contains('false·deny'));
      expect(pc.replies, hasLength(3));
      pc.close();
    },
  );
  for (final width in [600.0, 1100.0]) {
    testWidgets(
      'board keeps cancellation scoped with history and search at $width',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.reset);
        await pc.connect();
        await pc.start('Kiwio', ['api', 'app']);
        final target = await pc.start('AulaMás', ['doc']);
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('es'),
            home: SupervisorScreen(fleet: pc.fleet),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Activos · 2'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'aula');
        await tester.pumpAndSettle();
        expect(find.text('Kiwio'), findsNothing);
        await tester.tap(find.byTooltip('Cancelar supervisor'));
        await tester.pumpAndSettle();
        expect(pc.stopped, isEmpty);
        await tester.tap(find.text('Cancelar jornada'));
        await tester.pumpAndSettle();
        expect(pc.stopped, [target.jobs.single['session']]);
        await tester.tap(find.text('Historial · 1'));
        await tester.pumpAndSettle();
        expect(find.text('AulaMás'), findsOneWidget);
        expect(find.text('Kiwio'), findsNothing);
        await tester.tap(find.text('AulaMás'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Actividad'));
        await tester.pumpAndSettle();
        expect(find.text('Supervisor creado'), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        pc.close();
      },
    );
  }
}
