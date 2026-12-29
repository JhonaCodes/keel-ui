import 'package:keel_ui/src/modules/workspaces/runtime.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:keel_core/core/keel_core_runtime.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agents/service/chat_attachment_store.dart';
import 'package:keel_e2e_panel/keel_e2e_panel.dart' show E2eLocalizations;
import 'package:logger_rs/logger_rs.dart';
import 'package:mcpe2e/mcpe2e.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/core/ui/app_text_scale.dart';
import 'package:keel_ui/src/modules/dock/ui/dock_shell.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/host/keel_host_impl.dart';
import 'package:keel_ui/src/core/services/agent_bridge_channel.dart';
import 'package:keel_core/core/services/app_window_arguments.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/legacy_json_migration.dart';
import 'package:keel_ui/src/core/services/station_to_project_migration.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/core/services/main_window_size.dart';
import 'package:keel_ui/src/core/ui/app_locale.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/app_update/app_update.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:keel_ui/src/integrations/catalog_bridge/catalog_bridge.dart';
import 'package:keel_ui/src/integrations/gpt_mcp_node/gpt_mcp_node.dart';
import 'package:keel_ui/src/integrations/jobs_api/jobs_api.dart';
import 'package:keel_ui/src/integrations/keel_e2e/keel_e2e.dart';
import 'package:keel_core/integrations/boards_mcp/boards_mcp.dart';
import 'package:keel_core/integrations/rea/rea.dart'
    show seedReaSkill, seedReaWorkflow;
import 'package:keel_core/integrations/laya_mcp/laya_mcp.dart';
import 'package:keel_core/integrations/requirements_mcp/requirements_mcp.dart';
import 'package:keel_core/integrations/roadmap_mcp/roadmap_mcp.dart';
import 'package:keel_core/integrations/catalog_shape/catalog_shape.dart';
import 'package:keel_ui/src/integrations/fault_journal/fault_journal.dart';
import 'package:keel_ui/src/integrations/system_vault/system_vault.dart';
import 'package:keel_core/integrations/session_plan_mcp/session_plan_mcp_server.dart';
import 'package:keel_core/integrations/user_tools_mcp/user_tools_mcp_server.dart';
import 'package:keel_core/integrations/context_mcp/context_mcp_server.dart';
import 'package:keel_core/modules/agents/model/file_edit.dart';
import 'package:keel_core/modules/agents/model/file_editor_window_arguments.dart';
import 'package:keel_ui/src/modules/agents/ui/screen/agents_screen.dart';
import 'package:keel_ui/src/modules/agents/ui/screen/file_editor_window.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/service/session_survival.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/pr_review_watch_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/app_status/ui/widget/app_busy_overlay.dart';
import 'package:keel_ui/src/modules/app_status/viewmodel/app_status_viewmodel.dart';
import 'package:keel_core/modules/assistant/model/assistant_window_arguments.dart';
import 'package:keel_ui/src/modules/assistant/model/keelai_seed.dart';
import 'package:keel_ui/src/modules/assistant/repository/keel_ai_defaults_store.dart';
import 'package:keel_core/modules/projects/model/roadmap_format_skill.dart';
import 'package:keel_ui/src/modules/workflows/model/e2e_device_workflow.dart';
import 'package:keel_ui/src/modules/assistant/service/assistant_window_boot.dart';
import 'package:keel_ui/src/modules/assistant/service/assistant_window_bridge.dart';
import 'package:keel_ui/src/modules/assistant/ui/screen/assistant_window.dart';
import 'package:keel_ui/src/modules/keel_remote/service/desktop_node_quit_hook.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

Future<void> main(List<String> rawArgs) async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  final windowController = await WindowController.fromCurrentEngine();
  final json = AppWindowArguments.decode(windowController.arguments);
  final businessId =
      json?['businessId'] as String? ?? AppWindowArguments.idMain;

  switch (businessId) {
    case FileEditorWindowArguments.id:
      LocalDatabase.markUnavailable();
      runApp(
        FileEditorWindow(arguments: FileEditorWindowArguments.fromJson(json!)),
      );
      _showWhenPainted(windowController);

    case AssistantWindowArguments.id:
      await prepareAssistantEngine();
      runApp(const AssistantWindow());
      _showWhenPainted(windowController);

    // Sub-windows (e.g. the file editor) add their own case here, using
    // AppWindowArguments as the JSON contract and window_manager to size
    // and show themselves — see openAppWindow in app_window_service.dart.
    // They deliberately get NO database, NO seed, and NO MCP servers: each
    // sub-window is another Flutter engine, and duplicating that init gave
    // every window its own LMDB handle and two extra HTTP servers backed by
    // empty ViewModels.
    case AppWindowArguments.idMain:
    default:
      // Wires the `keel_core` persistence contract to this host's concrete
      // `flutter_local_db` backend before any repository moved to
      // `keel_core` can touch `KeelStore.instance`. `KeelCoreRuntime.start`
      // (below) assigns it again — harmless, `KeelStore.instance` is just a
      // field — but THIS assignment has to happen first: nothing between
      // here and `LocalDatabase.ensureInitialized()` may read it, and nothing
      // before this line may either.
      KeelStore.instance = const FlutterLocalDbStore();
      WorkspaceRuntime.install();
      await LocalDatabase.ensureInitialized();
      final appSupportPath = (await getApplicationSupportDirectory()).path;
      ChatAttachmentStore.appSupportDirectoryPath = appSupportPath;
      // Apenas hay dónde escribir, y antes que nada más: de acá en adelante
      // toda excepción queda anotada en vez de morir en una consola que
      // quizá nadie tenga abierta. Va después de la base a propósito — un
      // diario que arranca sin dónde guardar se apaga solo en el primer
      // intento.
      installFaultCapture();
      await migrateLegacyJsonIfNeeded();
      await migrateStationsToProjects();
      // Después de la base (lee el tamaño guardado) y antes de runApp: la
      // ventana nativa abre con el tamaño del xib, que es demasiado chico
      // para las tres columnas.
      await MainWindowSize.restore();
      KeelE2eQuitHook.install();
      // Debug builds only: lets development tooling read and drive this
      // window over localhost (mcpe2e). Never in a release build.
      if (kDebugMode) {
        try {
          await McpEventServer.start();
        } on Exception catch (error) {
          Log.w('mcpe2e server not started: $error');
        }
      }
      // Boots every engine store (the former `reactive_notifier` ViewModels
      // now living in `keel_core`) and assigns the host seam. Must run
      // before any of the seeding/MCP-server calls below, which read or
      // write through those stores.
      KeelCoreRuntime.start(
        store: const FlutterLocalDbStore(),
        host: const KeelHostImpl(),
        // With this, a Claude turn goes on when Keel closes and the MCP
        // servers it talks to come back on the same port and token.
        survivalDirectory: p.join(appSupportPath, 'survival'),
      );

      await Future.wait([seedKeelAi(), KeelAiDefaultsStore.instance.restore()]);
      await seedRoadmapFormatSkill();
      await seedRoadmapFormatWorkflow();
      // REA: la skill y el workflow de fidelidad. Solo se crean si faltan:
      // el usuario los edita en Procesos. El servidor arranca solo cuando
      // un turno lo pide.
      await seedReaSkill();
      await seedReaWorkflow();
      await seedE2eDeviceWorkflow();
      await AssistantMcpServer.start();
      // Deja escrito dónde escuchar el catálogo de ESTA instancia, para que
      // un cliente MCP de escritorio ajeno (ChatGPT) pueda alcanzarlo. Va
      // después de `KeelCoreRuntime.start`, que es quien levanta el
      // servidor: acá solo se espera a que tenga puerto y se publica.
      await CatalogBridgeService.instance.notifier.start();
      // GPT MCP as node `pc`: ChatGPT reaches this PC through keel-api, only
      // in the folders granted in Settings. Never blocks the start.
      unawaited(GptMcpNodeService.instance.notifier.start());
      await UserToolsMcpServer.start();
      await ContextMcpServer.start();
      await SessionPlanMcpServer.ensureStarted();
      await RoadmapMcpServer.ensureStarted();
      await RequirementsMcpServer.ensureStarted();
      await BoardsMcpServer.ensureStarted();
      await LayaMcpServer.ensureStarted();
      await const KeelHostImpl().ensureDecisionGateStarted();
      await JobsApiService.instance.notifier.start();
      // Optional and never blocking: a session kept from before points the
      // Keel API client at the person's own server. Without one, nothing
      // leaves this machine.
      unawaited(KeelAccountService.instance.notifier.restore());
      // This PC as a keel-api node, when it was connected as one: it runs
      // with its own token, so it does not wait for the account above. Main
      // window only — sub-windows never reach this branch.
      DesktopNodeQuitHook.install();
      unawaited(DesktopNodeService.instance.notifier.resume());
      // After every MCP server a turn talks to is up: a turn that went on
      // while Keel was closed looks for them where it knew them.
      unawaited(_returnToWork());
      _registerAgentBridgeHandler();

      // Los catálogos se cargan mientras la app ya se ve, con la barra de
      // arriba prendida. Antes esto pasaba detrás de un gate que reemplazaba
      // la pantalla entera por un spinner que ni siquiera podía girar.
      unawaited(
        AppStatusService.instance.notifier.during(
          'Cargando tu sistema',
          awaitCatalogsReady,
        ),
      );
      // Callado y sin bloquear: un `git fetch` sobre el repo de Keel para
      // saber si hay commits nuevos. Si no los hay —lo normal— nadie se
      // entera de que se preguntó.
      unawaited(AppUpdateService.instance.notifier.check());
      // Read only, every few minutes: new review comments on the pull
      // requests sessions opened go to those sessions.
      unawaited(PrReviewWatchService.instance.notifier.start());
      runApp(const KeelUiApp());
  }
}

/// Goes back to what was running and to the screen that was open. In this
/// order, so the screen shows what runs as running from the start.
Future<void> _returnToWork() async {
  await SessionSurvival.instance.install();
  await WorkspaceService.instance.notifier.restoreScreen();
}

/// Muestra esta sub-ventana recién cuando su engine pintó un frame.
///
/// Las sub-ventanas se crean ocultas (`hiddenAtLaunch`) justamente para
/// esto: si la ventana aparece mientras el engine todavía arranca, lo que
/// se ve es una superficie sin nada, o sea un rectángulo negro. El engine
/// que la va a llenar es el único que sabe cuándo está listo.
void _showWhenPainted(WindowController controller) {
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await controller.show();
    // El foco viene con el show y no antes: la ventana se configuraba y se
    // enfocaba desde `initState`, con lo cual se mostraba dos veces y la
    // primera era sin píxeles.
    await windowManager.focus();
  });
}

void _registerAgentBridgeHandler() {
  agentBridgeChannel.setMethodCallHandler((call) async {
    // The assistant window speaks its own sub-protocol: one String JSON
    // payload per call, answered (sometimes) with a String JSON state.
    if (call.method.startsWith('assistant.')) {
      return AssistantWindowBridge.instance.handleCall(
        call.method.substring('assistant.'.length),
        call.arguments as String? ?? '',
      );
    }

    final args = (call.arguments as Map).cast<String, dynamic>();

    // Un archivo abierto desde una sesión trae su proyecto: la pregunta y la
    // edición vuelven al miembro que lo cambió, no a un agente suelto.
    final projectId = args['projectId'] as String? ?? '';
    final profileId = args['profileId'] as String? ?? '';
    switch ((call.method, projectId.isEmpty)) {
      case ('askAboutLine', true):
        await AgentsService.instance.notifier.askAboutLine(
          args['agentId'] as String,
          filePath: args['filePath'] as String,
          lineNumber: args['lineNumber'] as int,
          lineContent: args['lineContent'] as String,
          question: args['question'] as String,
        );
      case ('askAboutLine', false):
        await ProjectsService.instance.notifier.askAboutLine(
          projectId,
          profileId: profileId,
          filePath: args['filePath'] as String,
          lineNumber: args['lineNumber'] as int,
          lineContent: args['lineContent'] as String,
          question: args['question'] as String,
        );
      case ('recordManualEdit', true):
        AgentsService.instance.notifier.recordManualEdit(
          args['agentId'] as String,
          FileEdit(
            path: args['filePath'] as String,
            beforeContent: args['beforeContent'] as String,
            afterContent: args['afterContent'] as String,
          ),
        );
      case ('recordManualEdit', false):
        await ProjectsService.instance.notifier.recordManualEdit(
          projectId,
          profileId: profileId,
          filePath: args['filePath'] as String,
        );
    }
    return null;
  });
}

class KeelUiApp extends StatelessWidget {
  const KeelUiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) {
        return MaterialApp(
          title: 'Keel',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          // Cambiar el idioma en Ajustes actualiza esto en vivo: es el mismo
          // AppSettings que ya sostiene el resto de la configuración.
          locale: localeForLanguageCode(settings.language),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            // El panel de keel-e2e trae sus propias strings (E2E tab):
            // `E2eScreen` llama `E2eLocalizations.of(context)` y revienta
            // sin este delegate en el árbol.
            E2eLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          // Arriba de todo, incluidos los paneles laterales: son rutas de
          // este mismo Navigator, y el `builder` los envuelve.
          // La columna de Keel AI / Flow va acá, fuera del Navigator: los
          // paneles del rail se abren a su izquierda y navegar no la toca.
          // El tamaño general de la letra (Ajustes, ⌘+ / ⌘−) escala toda la
          // ventana, columna de Keel AI incluida.
          builder: (context, child) => AppTextScale(
            size: settings.textSize,
            child: AppBusyOverlay(child: DockShell(child: child!)),
          ),
          home: const VaultBootGate(child: AgentsScreen()),
        );
      },
    );
  }
}
