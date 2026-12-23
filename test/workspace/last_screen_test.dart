import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/last_screen.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/repository/last_screen_repository.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// The chat that comes back open is covered by `chat_survival_test.dart`:
/// opening one here would start its process.
void main() {
  KeelStore.instance = _MemoryStore();
  final projects = ProjectsService.instance.notifier;
  late String projectId;
  late String sessionId;

  setUp(() async {
    await projects.ready;
    projects.createProject(
      name: 'portal',
      purpose: '',
      workingDirectory: '/tmp/portal',
      profileIds: const [],
      workflowIds: const [],
      ruleNames: const [],
      knowledgeBaseNames: const [],
    );
    projectId = projects.data.projects.single.id;
    projects.createSession(projectId);
    sessionId = projects.data.projects.single.activeSessionId!;
  });

  tearDown(() => projects.deleteProject(projectId));

  /// Quits with [open] on screen and opens Keel again.
  Future<WorkspaceViewModel> reopenAfter(
    void Function(WorkspaceViewModel navigator) open, {
    void Function()? meanwhile,
  }) async {
    final before = WorkspaceViewModel();
    open(before);
    await before.rememberScreen();
    projects
      ..showProjectState(projectId)
      ..clearSelectedProject();
    meanwhile?.call();
    final after = WorkspaceViewModel();
    await after.restoreScreen();
    return after;
  }

  test('the session that was open comes back open', () async {
    final navigator = await reopenAfter(
      (navigator) => navigator.openSession(projectId, sessionId),
    );

    expect(navigator.data.lens, WorkspaceLens.session);
    expect(projects.data.selectedProjectId, projectId);
    expect(projects.data.selectedProject?.activeSessionId, sessionId);
  });

  test('the boards of a project come back open', () async {
    final navigator = await reopenAfter(
      (navigator) => navigator.openBoards(projectId),
    );

    expect(navigator.data.lens, WorkspaceLens.boards);
    expect(projects.data.selectedProjectId, projectId);
  });

  test('a session that no longer exists opens its project', () async {
    await const LastScreenRepository().save(
      LastScreen(
        lens: WorkspaceLens.session,
        projectId: projectId,
        sessionId: 'gone',
      ),
    );
    projects
      ..showProjectState(projectId)
      ..clearSelectedProject();
    final navigator = WorkspaceViewModel();

    await navigator.restoreScreen();

    expect(navigator.data.lens, WorkspaceLens.projectState);
    expect(projects.data.selectedProjectId, projectId);
  });

  test('where the person already went wins over the last screen', () async {
    await const LastScreenRepository().save(
      LastScreen(
        lens: WorkspaceLens.session,
        projectId: projectId,
        sessionId: sessionId,
      ),
    );
    final navigator = WorkspaceViewModel()..openBoards(projectId);

    await navigator.restoreScreen();

    expect(navigator.data.lens, WorkspaceLens.boards);
  });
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
