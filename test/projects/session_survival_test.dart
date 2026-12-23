import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/resolution_preflight.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_live_turn.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/repository/projects_repository.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/modules/projects/service/resolution_engine.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/modules/workflows/service/workflows_store.dart';

import 'package:keel_ui/src/modules/projects/service/session_survival.dart';

final _epoch = DateTime(2026, 12, 16);

/// A project whose sessions were caught by the app closing: one mid-node and
/// resumable, two mid-node and not resumable, and two that were not running
/// anything and must come back untouched.
Project _projectCaughtByQuit(String workflowId) {
  ResolutionCase caseWith(ResolutionCaseStatus status) => ResolutionCase(
    id: 'case',
    ownerRole: 'implementador',
    status: status,
    preflight: const ResolutionPreflight(performed: true),
    nodes: const [
      WorkNode(
        id: 'plan',
        kind: WorkNodeKind.triage,
        ownerRole: 'implementador',
        title: 'Planificar',
        status: WorkNodeStatus.done,
        attempts: 1,
      ),
      WorkNode(
        id: 'implement',
        kind: WorkNodeKind.implementation,
        ownerRole: 'implementador',
        title: 'Implementar',
        dependencyIds: ['plan'],
        status: WorkNodeStatus.running,
        attempts: 2,
      ),
      WorkNode(
        id: 'verify',
        kind: WorkNodeKind.verification,
        ownerRole: 'auditor',
        title: 'Verificar',
        dependencyIds: ['implement'],
      ),
    ],
  );

  Session midNode(
    String id, {
    required ResolutionCase resolution,
    String? workflow,
  }) => Session(
    id: id,
    title: id,
    createdAt: _epoch,
    workflowId: workflow ?? workflowId,
    request: 'Que las sesiones sobrevivan al cierre.',
    isRunning: true,
    resolutionCase: resolution,
    cliSessionsByExecutionId: const {'node:implement': 'conv-42'},
    liveTurn: const SessionLiveTurn(profileId: 'dev'),
  );

  return Project(
    id: 'project',
    name: 'keel-ui',
    purpose: '',
    workingDirectory: '/tmp',
    createdAt: _epoch,
    workflowIds: [workflowId],
    activeWorkflowId: workflowId,
    sessions: [
      midNode('resumable', resolution: caseWith(ResolutionCaseStatus.active)),
      midNode('blocked', resolution: caseWith(ResolutionCaseStatus.blocked)),
      midNode(
        'workflow-gone',
        resolution: caseWith(ResolutionCaseStatus.active),
        workflow: 'deleted-workflow',
      ),
      Session(
        id: 'idle',
        title: 'idle',
        createdAt: _epoch,
        workflowId: workflowId,
        resolutionCase: ResolutionCase(
          id: 'idle-case',
          ownerRole: 'implementador',
          status: ResolutionCaseStatus.active,
          preflight: const ResolutionPreflight(performed: true),
          nodes: const [
            WorkNode(
              id: 'publish',
              kind: WorkNodeKind.custom,
              ownerRole: 'implementador',
              status: WorkNodeStatus.paused,
            ),
          ],
        ),
      ),
      Session(
        id: 'finished',
        title: 'finished',
        createdAt: _epoch,
        workflowId: workflowId,
        status: SessionStatus.finished,
      ),
    ],
  );
}

/// What a fresh launch does before showing anything: read the disk and pass
/// every session through keel-core's real revive.
Future<void> _relaunchFromDisk() async {
  final loaded = await ProjectsRepository().load();
  ProjectsStore.instance.updateState(
    ProjectsState(
      projects: [
        for (final project in loaded)
          project.copyWith(
            sessions: [
              for (final session in project.sessions)
                ProjectsStore.revivedSession(session, project, ''),
            ],
          ),
      ],
    ),
  );
}

Session _session(String id) => ProjectsStore
    .instance
    .data
    .projects
    .single
    .sessions
    .singleWhere((session) => session.id == id);

void main() {
  final disk = _MemoryStore();
  KeelStore.instance = disk;

  late String workflowId;
  final resumed = <String>[];

  setUpAll(() async {
    // Let the store finish its own first load (an empty disk) so it never
    // lands on top of the state each test seeds.
    await ProjectsStore.instance.ready;
    WorkflowsStore.instance.createWorkflow(
      name: 'keel-rapido',
      whenToApply: 'Trabajo general.',
      policy: const WorkflowPolicy(resolutionRole: 'implementador'),
    );
    workflowId = WorkflowsStore.instance.data.workflows.single.id;
  });

  setUp(() {
    disk.records.removeWhere((key, _) => !key.startsWith('workflow'));
    resumed.clear();
    SessionSurvival.instance.resumeWorkflow = (projectId, sessionId) async =>
        resumed.add('$projectId/$sessionId');
    ProjectsStore.instance.updateState(
      ProjectsState(projects: [_projectCaughtByQuit(workflowId)]),
    );
  });

  test('quitting writes the node, its attempt and the provider conversation '
      'that were only in memory', () async {
    await SessionSurvival.instance.persistOnQuit();

    final onDisk = (await ProjectsRepository().load()).single.sessions
        .singleWhere((session) => session.id == 'resumable');
    final node = onDisk.resolutionCase!.nodes.singleWhere(
      (node) => node.id == 'implement',
    );
    expect(onDisk.isRunning, isTrue);
    expect(node.status, WorkNodeStatus.running);
    expect(node.attempts, 2);
    expect(onDisk.cliSessionsByExecutionId, {'node:implement': 'conv-42'});
  });

  test('relaunching resumes the interrupted session from its node by itself, '
      'without reopening the closed one', () async {
    await SessionSurvival.instance.persistOnQuit();
    await _relaunchFromDisk();

    await SessionSurvival.instance.resumeOnLaunch();

    expect(resumed, ['project/resumable']);
    final session = _session('resumable');
    expect(session.status, SessionStatus.running);
    expect(session.cliSessionsByExecutionId, {'node:implement': 'conv-42'});
    // What the engine does with it once resumed: only the interrupted node
    // goes back to work; the closed one stays closed.
    final reopened = ResolutionEngine.settleStalled(session.resolutionCase!);
    expect(
      {for (final node in reopened.resolution.nodes) node.id: node.status},
      {
        'plan': WorkNodeStatus.done,
        'implement': WorkNodeStatus.pending,
        'verify': WorkNodeStatus.pending,
      },
    );
    expect(_session('idle').status, SessionStatus.running);
    expect(_session('finished').status, SessionStatus.finished);
  });

  test('a session whose turn went on without Keel is not run a second '
      'time', () {
    final caught = _projectCaughtByQuit(workflowId);
    final wentOn = caught.copyWith(
      sessions: [
        for (final session in caught.sessions)
          session.copyWith(isRunning: session.id == 'resumable'),
      ],
    );

    final interrupted = SessionSurvival.planFor([
      wentOn,
    ], hasWorkflow: (_) => true);

    expect(
      [for (final session in interrupted) session.sessionId],
      ['blocked', 'workflow-gone'],
    );
  });

  test('a session that cannot be resumed is closed as interrupted with the '
      'reason in its thread, never left running', () async {
    await SessionSurvival.instance.persistOnQuit();
    await _relaunchFromDisk();

    await SessionSurvival.instance.resumeOnLaunch();

    for (final (id, reason) in [
      ('blocked', 'blocked'),
      ('workflow-gone', 'ya no existe'),
    ]) {
      final session = _session(id);
      expect(session.status, SessionStatus.failed, reason: id);
      expect(
        session.resolutionCase!.nodes.where(
          (node) => node.status == WorkNodeStatus.running,
        ),
        isEmpty,
        reason: id,
      );
      expect(session.messages.last.role, ChatRole.error, reason: id);
      expect(session.messages.last.text, contains('Implementar'), reason: id);
      expect(session.messages.last.text, contains(reason), reason: id);
    }
    expect(resumed, isNot(contains('project/blocked')));
    expect(resumed, isNot(contains('project/workflow-gone')));
  });

  test(
    'a resume that fails is reported in the session, not swallowed',
    () async {
      SessionSurvival.instance.resumeWorkflow = (_, _) async =>
          throw StateError('claude no arrancó');
      await SessionSurvival.instance.persistOnQuit();
      await _relaunchFromDisk();

      await SessionSurvival.instance.resumeOnLaunch();
      await pumpEventQueue();

      final session = _session('resumable');
      expect(session.status, SessionStatus.failed);
      expect(session.messages.last.role, ChatRole.error);
      expect(session.messages.last.text, contains('claude no arrancó'));
    },
  );
}

class _MemoryStore implements KeelStore {
  final Map<String, Map<String, dynamic>> records = {};

  @override
  Future<void> put(String key, Map<String, dynamic> data) async =>
      records[key] = data;

  @override
  Future<Map<String, dynamic>?> get(String key) async => records[key];

  @override
  Future<void> delete(String key) async => records.remove(key);

  @override
  Future<List<Map<String, dynamic>>> getAllWithPrefix(String prefix) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) entry.value,
  ];

  @override
  Future<List<({String key, Map<String, dynamic> data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) (key: entry.key, data: entry.value),
  ];

  @override
  Future<void> replaceAllWithPrefix(
    String prefix,
    List<Map<String, dynamic>> items,
  ) async {
    records.removeWhere((key, _) => key.startsWith(prefix));
    for (final item in items) {
      records['$prefix${item['id']}'] = item;
    }
  }
}
