import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'dart:convert';
import 'dart:io';
import 'package:keel_ui/src/modules/automode/ui/supervisor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/integrations/node_link/node_link.dart';
import 'package:keel_core/protocol/keel_protocol.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';
import 'package:keel_ui/src/modules/automode/ui/supervisor_panel.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';

class _Store implements KeelStore {
  final entries = <String, SupervisorMap>{};
  @override
  Future<Map<String, dynamic>?> get(String key) async => entries[key];
  @override
  Future<List<({String key, SupervisorMap data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final e in entries.entries)
      if (e.key.startsWith(prefix))
        (key: e.key, data: jsonDecode(jsonEncode(e.value)) as SupervisorMap),
  ];
  @override
  Future<void> put(String key, Map<String, dynamic> data) async {
    entries[key] = jsonDecode(jsonEncode(data));
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Api implements KeelApiClient {
  @override
  String get nodeId => 'pc';
  Map<String, dynamic>? state;
  bool down = false;
  @override
  Future<KeelApiAnswer> call(
    String endpoint,
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    if (down) throw StateError('offline');
    switch (body?['action']) {
      case 'start':
        state = {
          'id': '1',
          'until': body!['until'],
          'jobs': [
            <String, dynamic>{
              'project': 'a',
              'goal': 'check',
              'phase': 'queued',
            },
          ],
        };
      case 'claim':
        state!['jobs'][0]['phase'] = 'starting';
      case 'report':
        state!['jobs'][0].addAll({
          'phase': body!['phase'],
          'session': body['session'],
        });
      case 'stop':
        state!['jobs'][0]['phase'] = 'stopped';
    }
    return (status: 200, text: jsonEncode(state));
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Vm extends DesktopSupervisor {
  final repairs = <String?>[];
  @override
  Future<void> resolve(
    String project,
    Session s,
    String decisionId,
    String answer,
    bool? approve,
    String? reopen,
  ) async {
    repairs.add(reopen);
  }

  final cancelled = <String>[];
  @override
  void boundRetries(String sid) {}
  @override
  void pauseSession(String project, String sid) {
    final p = projects.first;
    projects = [
      p.copyWith(
        sessions: [
          p.sessions.first.copyWith(
            status: SessionStatus.failed,
            isRunning: false,
          ),
        ],
      ),
    ];
  }

  @override
  void cancelSession(String project, String sid) => cancelled.add(sid);
  @override
  List<Project> projects = [
    Project(
      id: 'a',
      name: 'api',
      purpose: '',
      workingDirectory: '/test',
      createdAt: DateTime(2026),
    ),
  ];
}

class _Host implements NodeLinkHost {
  _Host(this.vm);
  final _Vm vm;
  int starts = 0;
  @override
  Future<NodeRunResult> run(KeelCommand command) async {
    starts++;
    vm.projects = [
      vm.projects.first.copyWith(
        sessions: [
          Session(
            id: 'new',
            title: 'check',
            createdAt: DateTime.now(),
            isRunning: true,
          ),
        ],
      ),
    ];
    return (true, null, {'sessionId': 'new'});
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  Session waiting(
    String detail, {
    SessionDecisionKind kind = SessionDecisionKind.question,
    String step = 'contrato',
  }) => Session(
    id: 'new',
    title: 'test',
    createdAt: DateTime.now(),
    resolutionCase: const ResolutionCase(
      id: 'c',
      ownerRole: 'dev',
      nodes: [
        WorkNode(
          id: 'implementar',
          kind: WorkNodeKind.custom,
          status: WorkNodeStatus.done,
          ownerRole: 'dev',
        ),
        WorkNode(
          id: 'publicar',
          kind: WorkNodeKind.custom,
          status: WorkNodeStatus.paused,
          ownerRole: 'dev',
        ),
      ],
    ),
    decisions: [
      SessionDecision(
        id: 'd',
        kind: kind,
        workNodeId: step,
        profileId: 'reviewer',
        title: 'Pregunta',
        detail: detail,
        createdAt: DateTime.now(),
      ),
    ],
  );
  test('local YOLO routes API and app repairs, never approves publishing', () {
    for (final text in [
      '¿Quién repara los defectos sin commit ni push?',
      '¿Puedes reabrir Implementación 1:1?',
    ]) {
      final s = waiting(text);
      expect(DesktopSupervisor.automaticDecision(s)?.reopen, 'implementar');
      expect(
        DesktopSupervisor.automaticDecision(s.copyWith(isRunning: true)),
        isNull,
      );
    }
    expect(
      DesktopSupervisor.automaticDecision(
        waiting(
          'publicar respuestas',
          kind: SessionDecisionKind.approval,
          step: 'publicar',
        ),
      ),
      isNull,
    );
    expect(
      DesktopSupervisor.automaticDecision(waiting('¿Qué precio?'))?.reopen,
      isNull,
    );
  });
  testWidgets('only active owned sessions dispatch repairs before cutoff', (
    tester,
  ) async {
    KeelStore.instance = _Store();
    final vm = _Vm(), api = _Api(), host = _Host(vm);
    vm.attach(api, host);
    await tester.pump();
    await vm.start(DateTime.now().add(const Duration(minutes: 5)), {
      'a': 'check',
    });
    vm.projects = [
      vm.projects.first.copyWith(sessions: [waiting('Reabrir implementación')]),
    ];
    vm.paused = true;
    await vm.refresh();
    expect(vm.repairs, isEmpty);
    vm.paused = false;
    await vm.refresh();
    expect(vm.repairs, ['implementar']);
    api.state!['until'] = 1;
    await vm.refresh();
    expect(vm.repairs, hasLength(1));
    expect(vm.cancelled, isEmpty);
    vm.detach(api);
  });
  test('cutoff rolls over at the selected minute', () {
    const t = TimeOfDay(hour: 10, minute: 0);
    expect(
      nextSupervisorCutoff(DateTime(2026, 12, 29, 3), t),
      DateTime(2026, 12, 29, 10),
    );
    expect(
      nextSupervisorCutoff(DateTime(2026, 12, 29, 10), t),
      DateTime(2026, 12, 30, 10),
    );
  });
  test('credit wait belongs to the same running session', () {
    final s = Session(
      id: 's',
      title: 't',
      createdAt: DateTime.now(),
      isRunning: true,
      messages: [
        ChatMessage(
          role: ChatRole.system,
          text: 'La sesión espera y reintenta sola cada 15 minutos',
          timestamp: DateTime.now(),
        ),
      ],
    );
    expect(DesktopSupervisor.phaseOf(s), 'credits');
    expect(DesktopSupervisor.phaseOf(s.copyWith(messages: [])), 'running');
    expect(
      DesktopSupervisor.phaseOf(s.copyWith(status: SessionStatus.finished)),
      'finished',
    );
  });
  testWidgets('cutoff leaves the claimed session running even offline', (
    tester,
  ) async {
    KeelStore.instance = _Store();
    final vm = _Vm(), api = _Api(), host = _Host(vm);
    vm.attach(api, host);
    await tester.pump();
    await vm.start(DateTime.now().add(const Duration(seconds: 6)), {
      'a': 'check',
    });
    expect(vm.jobs.single['phase'], 'running');
    expect(vm.parallel, 3);
    expect(vm.hasSlot('a'), isFalse);
    vm.parallel = 1;
    expect(vm.hasSlot('b'), isFalse);
    await vm.refresh();
    expect(host.starts, 1);
    api.down = true;
    await tester.pump(const Duration(seconds: 7));
    expect(vm.cancelled, isEmpty);
    expect(vm.offline, true);
    vm.detach(api);
  });
  testWidgets(
    'expired server window releases live sessions without cancellation',
    (tester) async {
      KeelStore.instance = _Store();
      final vm = _Vm(), api = _Api(), host = _Host(vm);
      vm.attach(api, host);
      await tester.pump();
      await vm.start(DateTime.now().add(const Duration(minutes: 5)), {
        'a': 'check',
      });
      api.state!['until'] = 1;
      api.state!['jobs'][0]['phase'] = 'stopped';
      await vm.refresh();
      expect(vm.expired, isTrue);
      expect(vm.active, isFalse);
      expect(vm.cancelled, isEmpty);
      expect(host.starts, 1);
      vm.detach(api);
    },
  );

  testWidgets('three sessions maximum and a shared checkout must wait', (
    tester,
  ) async {
    KeelStore.instance = _Store();
    final vm = _Vm(), api = _Api(), host = _Host(vm);
    vm.attach(api, host);
    await tester.pump();
    await vm.start(DateTime.now().add(const Duration(minutes: 5)), {
      'a': 'check',
    });
    vm.projects = [
      ...vm.projects,
      Project(
        id: 'b',
        name: 'alias',
        purpose: '',
        workingDirectory: '/test',
        createdAt: DateTime(2026),
      ),
    ];
    expect(vm.hasSlot('b'), isFalse);
    expect(vm.hasSlot('c'), isTrue);
    for (final id in ['d', 'e']) {
      api.state!['jobs'].add({
        'project': id,
        'phase': 'running',
        'goal': 'work',
        'session': 'external-$id',
      });
    }
    await vm.refresh();
    vm.parallel = 8;
    expect(vm.hasSlot('c'), isFalse);
    vm.detach(api);
  });

  testWidgets('supervisor explains unlinked desktop', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox(width: 320, child: SupervisorPanel())),
      ),
    );
    await tester.tap(find.text('Supervisor'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connect this desktop'), findsOneWidget);
  });

  testWidgets(
    'Automode opens the supervisor board without stacking another editor',
    (tester) async {
      KeelStore.instance = _Store();
      final vm = _Vm(), api = _Api(), host = _Host(vm);
      final fleet = SupervisorFleet(vm);
      await fleet.attach(api, host);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(width: 320, child: SupervisorPanel(fleet: fleet)),
          ),
        ),
      );
      await tester.tap(find.text('Supervisor'));
      await tester.pumpAndSettle();
      expect(find.text('New supervisor'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('No active supervisors'), findsOneWidget);
      expect(host.starts, 0);
      fleet.detach(api);
    },
  );

  testWidgets('pause preserves the claimed session and resumes before cutoff', (
    tester,
  ) async {
    KeelStore.instance = _Store();
    final vm = _Vm(), api = _Api(), host = _Host(vm);
    vm.attach(api, host);
    await tester.pump();
    await vm.start(DateTime.now().add(const Duration(minutes: 5)), {
      'a': 'check',
    });
    await vm.pauseRun();
    expect(vm.paused, true);
    expect(vm.jobs.single['phase'], 'waiting');
    await vm.refresh();
    expect(host.starts, 1);
    await vm.resumeRun();
    expect(vm.paused, false);
    expect(host.starts, 2);
    expect(vm.jobs.single['phase'], 'running');
    await vm.stop();
    expect(vm.finalReport, contains('api'));
    vm.detach(api);
  });
  test('plan reads free tasks and preserves selected context', () async {
    final tmp = await Directory.systemTemp.createTemp('keel-supervisor-test');
    addTearDown(() => tmp.delete(recursive: true));
    final folder = await Directory('${tmp.path}/TASKS').create();
    await File(
      '${folder.path}/one.md',
    ).writeAsString('---\nestado: libre\n---');
    await File(
      '${folder.path}/two.md',
    ).writeAsString('---\nestado: hecho\n---');
    final goal = await SupervisorGoal.analyze(
      'Kiwio',
      'Build',
      [_Vm().projects.first.copyWith(workingDirectory: tmp.path)],
      ['tasks'],
      true,
    );
    expect(SupervisorGoal.read(goal.toJson()).steps['a'], ['TASKS/one.md']);
    expect(goal.prompt('a'), contains('únicamente'));
  });
  testWidgets(
    'Supervisor uses the Knowledge panel geometry and back navigation',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1500, 900);
      addTearDown(tester.view.reset);
      KeelStore.instance = _Store();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openSupervisor(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(SupervisorScreen)),
        const Rect.fromLTWH(400, 0, 1100, 900),
      );
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(SupervisorScreen), findsNothing);
    },
  );
  testWidgets('objective editor generates a reviewable plan before starting', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1080, 960);
    addTearDown(tester.view.reset);
    KeelStore.instance = _Store();
    final vm = _Vm(), api = _Api(), host = _Host(vm);
    final fleet = SupervisorFleet(_Vm(), create: () => vm);
    await fleet.attach(api, host);
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SupervisorScreen(fleet: fleet)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('New supervisor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New objective'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.getSize(find.byType(AppBar).last).width, 760);
    await tester.enterText(find.byType(TextField).last, 'check');
    await tester.tap(find.text('api').last);
    await tester.pumpAndSettle();
    final analyze = tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Analyze and generate plan'),
        )
        .onPressed;
    expect(analyze, isNotNull);
    await tester.runAsync(() async {
      await (analyze as Future<void> Function())();
    });
    await tester.pumpAndSettle();
    expect(host.starts, 0);
    expect(find.text('Work plan'), findsOneWidget);
    await tester.tap(find.text('Save objective'));
    await tester.pumpAndSettle();
    expect(find.text('check'), findsOneWidget);
    await tester.tap(find.text('Start run'));
    await tester.pumpAndSettle();
    expect(host.starts, 1);
    expect(find.text('Pause'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel supervisor'));
    await tester.pumpAndSettle();
    expect(vm.cancelled, isEmpty);
    await tester.tap(find.text('Cancel run'));
    await tester.pumpAndSettle();
    expect(find.text('Final report'), findsOneWidget);
    expect(vm.cancelled, ['new']);
    expect(vm.active, isFalse);
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Supervisor created'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    fleet.detach(api);
  });
}
