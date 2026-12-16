import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/services/user_shell_path.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';

/// The 1:1 chat in plan mode, against a fake `claude` whose permission mode
/// is fixed for the life of its process — the real CLI's behaviour. Run with
/// `test/run_plan_mode_exit.sh`, which puts the fixture first on an isolated
/// PATH.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  final fakeCli = Platform.environment['KEEL_FAKE_PLAN'] != '1';
  final fixtureDir = Directory(
    Platform.environment['KEEL_PLAN_FIXTURE_DIR'] ?? Directory.systemTemp.path,
  );

  File logOf(String name) => File('${fixtureDir.path}/$name');
  List<String> linesOf(String name) =>
      logOf(name).existsSync() ? logOf(name).readAsLinesSync() : const [];

  Future<void> until(
    bool Function() condition,
    String failure, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final started = DateTime.now();
    while (!condition()) {
      if (DateTime.now().difference(started) > timeout) fail(failure);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  Future<({AgentsViewModel viewModel, String agentId})> planningAgent() async {
    // Never against the user's CLI.
    expect(
      await UserShellPath.locate('claude'),
      File('test/agents/fixtures/plan_cli/claude').absolute.path,
    );
    for (final entry in fixtureDir.listSync()) {
      entry.deleteSync(recursive: true);
    }
    final storage = Directory('${fixtureDir.path}/app')..createSync();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(pathProvider, (_) async => storage.path);
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));

    final viewModel = AgentsViewModel();
    await pumpEventQueue();
    viewModel.createAgent(
      'Planificador',
      model: kDefaultClaudeModelAlias,
      fullFileSystemAccess: false,
      effort: 'medium',
    );
    final agentId = viewModel.data.agents.last.id;
    viewModel.setAgentPlanMode(agentId, true);
    return (viewModel: viewModel, agentId: agentId);
  }

  Agent agentOf(AgentsViewModel viewModel, String agentId) =>
      viewModel.data.agents.singleWhere((agent) => agent.id == agentId);

  Future<void> settled(AgentsViewModel viewModel, String agentId) => until(
    () =>
        !agentOf(viewModel, agentId).isStreaming &&
        agentOf(viewModel, agentId).queuedMessages.isEmpty,
    'el chat nunca terminó sus turnos',
  );

  test('aprobar el plan con un turno en curso no lo mete en el proceso que '
      'arrancó en modo plan: sale en uno nuevo, sin modo plan', () async {
    final (:viewModel, :agentId) = await planningAgent();

    await viewModel
        .sendMessage(agentId, 'ESPONTANEO')
        .timeout(const Duration(seconds: 30));
    expect(agentOf(viewModel, agentId).planAwaitingDecision, isTrue);

    // The provider picked up on its own: a turn is in flight, on the
    // process started with --permission-mode plan, while the card is up.
    await until(
      () => logOf('spontaneous-waiting').existsSync(),
      'el proveedor nunca abrió su turno espontáneo',
    );
    expect(agentOf(viewModel, agentId).isStreaming, isTrue);

    viewModel.implementPlan(agentId);
    await settled(viewModel, agentId);

    expect(agentOf(viewModel, agentId).planMode, isFalse);
    final stdin = linesOf('stdin.log');
    expect(
      stdin.where((line) => line.contains('STEERED')),
      isEmpty,
      reason: 'la aprobación entró al proceso en modo plan: $stdin',
    );
    expect(
      stdin,
      contains(matches(RegExp(r'^\d+ normal Aprobé el plan'))),
      reason: 'la aprobación no corrió en un proceso sin modo plan: $stdin',
    );
    expect(linesOf('invocations.log').map((line) => line.split(' ')[1]), [
      'plan',
      'normal',
    ]);
  }, skip: fakeCli);

  test('conceder un rechazo de modo plan apaga el modo y sigue sin él, en vez '
      'de dar un permiso que no cambia nada', () async {
    final (:viewModel, :agentId) = await planningAgent();
    const tool = 'mcp__keelai-actions__list_projects';
    final settings = SettingsService.instance.notifier;
    final toolWasEnabled = settings.isExtraToolEnabled(tool);

    final firstTurn = viewModel.sendMessage(agentId, 'DENIEGA');
    await until(
      () => logOf('turn-waiting').existsSync(),
      'el proveedor nunca llegó al rechazo',
    );
    await until(
      () => agentOf(viewModel, agentId).pendingPermission != null,
      'el rechazo nunca llegó como tarjeta',
    );
    expect(
      agentOf(viewModel, agentId).pendingPermission!.isPlanModeRestriction,
      isTrue,
    );

    viewModel.respondToPermissionRequest(agentId, grant: true);
    await firstTurn.timeout(const Duration(seconds: 30));
    await settled(viewModel, agentId);

    expect(agentOf(viewModel, agentId).planMode, isFalse);
    expect(settings.isExtraToolEnabled(tool), toolWasEnabled);
    final stdin = linesOf('stdin.log');
    expect(
      stdin.where((line) => line.contains('STEERED')),
      isEmpty,
      reason: 'el «continúa» entró al proceso en modo plan: $stdin',
    );
    expect(linesOf('invocations.log').map((line) => line.split(' ')[1]), [
      'plan',
      'normal',
    ], reason: 'el turno siguiente siguió en modo plan: $stdin');
  }, skip: fakeCli);

  test('las tools de solo lectura de keelai-actions pasan el modo plan; las '
      'que escriben no', () {
    bool? readOnly(String name) => keelAiTools
        .singleWhere((tool) => tool.name == name)
        .toolAnnotations
        ?.readOnlyHint;

    for (final name in [
      'list_projects',
      'list_workflows',
      'list_catalog',
      'get_item',
      'read_session_thread',
      'inspect_session',
    ]) {
      expect(readOnly(name), isTrue, reason: name);
    }
    for (final name in ['delete_workflow', 'update_project', 'create_tool']) {
      expect(readOnly(name), isNot(isTrue), reason: name);
    }
  });
}
