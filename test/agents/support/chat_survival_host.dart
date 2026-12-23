import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:keel_core/core/keel_core_runtime.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/catalog_shape/catalog_shape.dart';
import 'package:keel_core/integrations/machine/machine.dart'
    show RunningProcesses;
import 'package:keel_core/integrations/usage_ledger/service/usage_ledger_store.dart';
import 'package:keel_core/modules/agent_profiles/service/agent_profiles_store.dart';
import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/service/chat_attachment_store.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/modules/workflows/service/workflows_store.dart';
import 'package:keel_ui/src/core/host/keel_host_impl.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/service/session_survival.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';
import 'package:path/path.dart' as p;
import 'package:reactive_notifier/reactive_notifier.dart';

/// Stands in for one launch of Keel, booted like `main.dart` does: a store on
/// disk, a chat and a project. `chat_survival_test.dart` runs it as a process
/// of its own, quits it halfway and starts another one
/// on the same data.
///
/// It appends to `LAUNCH_LOG` what the app shows, one JSON object per change.
/// `HOST_MODE` says what it does, and `HOST_QUIT_AT` the text that, once in a
/// thread, makes it quit the way Cmd+Q does.
Future<void> main() async {
  final environment = Platform.environment;
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final data = environment['HOST_DATA']!;
  ChatAttachmentStore.appSupportDirectoryPath = data;
  final store = await _FileStore.open(File(p.join(data, 'store.json')));
  KeelStore.instance = store;
  KeelCoreRuntime.start(
    store: store,
    host: const KeelHostImpl(),
    serveCatalog: false,
    survivalDirectory: p.join(data, 'survival'),
  );
  await awaitCatalogsReady();
  await UsageLedgerStore.instance.ready;
  await AssistantMcpServer.start();
  await const KeelHostImpl().ensureDecisionGateStarted();

  final log = File(environment['LAUNCH_LOG']!);
  var said = '';
  void show(String moment) {
    final now = jsonEncode(_screen(moment));
    if (now == said) return;
    said = now;
    log.writeAsStringSync('$now\n', mode: FileMode.append, flush: true);
  }

  final agents = AgentsService.instance.notifier;
  final projects = ProjectsStore.instance;
  final screen = WorkspaceService.instance.notifier;
  await SessionSurvival.instance.install();
  await screen.restoreScreen();
  // The window mounts once the state is back, and mounting a ViewModel born
  // without a widget calls its `init` again.
  final isMounted = Completer<void>();
  runApp(
    ReactiveViewModelBuilder<AgentsViewModel, AgentsState>(
      viewmodel: agents,
      build: (_, _, _) {
        if (!isMounted.isCompleted) isMounted.complete();
        return const SizedBox.shrink();
      },
    ),
  );
  await isMounted.future;
  show('opened');
  final showing = Timer.periodic(
    const Duration(milliseconds: 20),
    (_) => show('open'),
  );

  switch (environment['HOST_MODE']) {
    case 'chat' || 'idle-chat':
      agents.createAgent(
        'Chat',
        model: kDefaultClaudeModelAlias,
        fullFileSystemAccess: false,
        effort: 'medium',
      );
      screen.openAgent(agents.data.agents.single.id);
      if (environment['HOST_MODE'] == 'chat') {
        await _until(() => RunningProcesses.pids.isNotEmpty);
        unawaited(
          agents.sendMessage(agents.data.agents.single.id, 'Fix the login'),
        );
      }
    case 'project':
      await _seedProject(data);
      final project = projects.data.projects.single;
      screen.openSession(project.id, project.sessions.single.id);
      unawaited(projects.sendToChannel(project.id, 'Fix the login'));
    case 'other-cli':
      // One that cannot go on without the app, as codex or opencode.
      final cli = await Process.start('/bin/sleep', ['60']);
      File(p.join(data, 'launches')).writeAsStringSync('${cli.pid}\n');
      RunningProcesses.register(cli.pid, 'codex');
    case 'again-stop':
      await _until(() => '${_screen('')}'.contains('[t1-p2]'));
      for (final agent in agents.data.agents) {
        agents.stopAgent(agent.id);
      }
      for (final project in projects.data.projects) {
        projects.stopSession(project.id, project.sessions.single.id);
      }
      await _until(() => !_isAnyCliAlive(data));
  }

  switch (environment['HOST_QUIT_AT']) {
    case 'idle-process':
      await _until(
        () =>
            RunningProcesses.pids.isNotEmpty &&
            File(p.join(data, 'launches')).existsSync(),
      );
    case final text?:
      await _until(() => '${_screen('')}'.contains(text));
    case null:
      await _until(_isAtRest);
  }
  showing.cancel();
  show('quitting');
  await binding.handleRequestAppExit();
  exit(0);
}

bool _isAtRest() =>
    !AgentsService.instance.notifier.data.agents.any(
      (agent) => agent.isStreaming,
    ) &&
    !ProjectsStore.instance.data.projects.any(
      (project) => project.sessions.any((session) => session.isRunning),
    );

bool _isAnyCliAlive(String data) => File(p.join(data, 'launches'))
    .readAsLinesSync()
    .any((pid) => Process.runSync('/bin/kill', ['-0', pid]).exitCode == 0);

Future<void> _until(bool Function() isSo) async {
  while (!isSo()) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// What is on the screen: where it is, and both threads.
Map<String, dynamic> _screen(String moment) {
  final agents = AgentsService.instance.notifier.data;
  final projects = ProjectsStore.instance.data;
  final agent = agents.agents.firstOrNull;
  final session = projects.projects.firstOrNull?.sessions.firstOrNull;
  List<Map<String, String>> thread(List<ChatMessage>? messages) => [
    for (final message in messages ?? const <ChatMessage>[])
      {'role': message.role.name, 'text': message.text},
  ];
  return {
    'moment': moment,
    'pid': pid,
    'lens': WorkspaceService.instance.notifier.data.lens.name,
    'isChatOpen': agent != null && agents.selectedAgentId == agent.id,
    'isSessionOpen':
        session != null &&
        projects.selectedProject?.activeSessionId == session.id,
    'isChatRunning': agent?.isStreaming ?? false,
    'isSessionRunning': session?.isRunning ?? false,
    'chat': thread(agent?.messages),
    'session': thread(session?.messages),
    'nodes': _nodesOf(session),
    'ledger': UsageLedgerStore.instance.data.entries.length,
  };
}

Map<String, String> _nodesOf(Session? session) => {
  for (final node in session?.resolutionCase?.nodes ?? const <WorkNode>[])
    node.id: '${node.status.name} ${node.attempts}',
};

Future<void> _seedProject(String data) async {
  await mergeCatalogJson({
    'profiles': [
      {
        'name': 'dev-a',
        'role': 'implementador',
        'systemPrompt': '',
        'skills': <String>[],
        'rules': <String>[],
        'hooks': <String>[],
        'tools': <String>[],
        'mcpServers': <String>[],
        'knowledgeBaseNames': <String>[],
        'canManageSystem': false,
        'provider': 'claude',
        'model': 'sonnet',
        'effort': 'medium',
      },
    ],
    'workflows': [
      {
        'name': 'one-step',
        'whenToApply': 'a change',
        'skillNames': <String>[],
        'buildsRoadmap': false,
        'kind': 'general',
        'policy': {'resolutionRole': 'implementador'},
        'capabilities': [
          {
            'id': 'build',
            'title': 'Build',
            'instruction': 'BUILD',
            'role': 'implementador',
          },
        ],
      },
    ],
  });
  final work = await Directory(p.join(data, 'work')).create();
  final workflowId = WorkflowsStore.instance.data.workflows
      .firstWhere((workflow) => workflow.name == 'one-step')
      .id;
  final error = ProjectsStore.instance.createProject(
    name: 'survives',
    purpose: '',
    workingDirectory: work.path,
    profileIds: [
      AgentProfilesStore.instance.data.profiles
          .firstWhere((profile) => profile.name == 'dev-a')
          .id,
    ],
    workflowIds: [workflowId],
    ruleNames: const [],
    knowledgeBaseNames: const [],
    activeWorkflowId: workflowId,
  );
  if (error != null) throw StateError(error);
  final projects = ProjectsStore.instance;
  projects.createSession(projects.data.projects.single.id);
}

/// The database of the app: every write is on disk before it returns.
class _FileStore implements KeelStore {
  _FileStore._(this._file);

  static Future<_FileStore> open(File file) async {
    final store = _FileStore._(file);
    if (await file.exists()) {
      final saved =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      store._records.addAll(saved.cast<String, Map<String, dynamic>>());
    }
    return store;
  }

  final File _file;
  final Map<String, Map<String, dynamic>> _records = {};

  void _save() => File('${_file.path}.next')
    ..writeAsStringSync(jsonEncode(_records))
    ..renameSync(_file.path);

  @override
  Future<void> put(String key, Map<String, dynamic> data) async {
    _records[key] = data;
    _save();
  }

  @override
  Future<Map<String, dynamic>?> get(String key) async => _records[key];

  @override
  Future<void> delete(String key) async {
    _records.remove(key);
    _save();
  }

  @override
  Future<List<Map<String, dynamic>>> getAllWithPrefix(String prefix) async => [
    for (final entry in await entriesWithPrefix(prefix)) entry.data,
  ];

  @override
  Future<List<({String key, Map<String, dynamic> data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final entry in _records.entries)
      if (entry.key.startsWith(prefix)) (key: entry.key, data: entry.value),
  ];

  @override
  Future<void> replaceAllWithPrefix(
    String prefix,
    List<Map<String, dynamic>> items,
  ) async {
    _records.removeWhere((key, _) => key.startsWith(prefix));
    for (final item in items) {
      _records['$prefix${item['id']}'] = item;
    }
    _save();
  }
}
