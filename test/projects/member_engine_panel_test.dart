import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/projects/model/member_tuning.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/member_engine_panel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  group('motores de respaldo del miembro en el proyecto', () {
    final epoch = DateTime(2026);
    final codex = AgentEngine(
      provider: AgentProvider.codex,
      model: defaultModelFor(AgentProvider.codex),
      effort: 'medium',
    );
    final member = AgentProfile(
      id: 'agent',
      name: 'coder',
      role: 'implementador',
      systemPrompt: '',
      model: 'sonnet',
      effort: 'medium',
      fallbackEngines: [codex],
      createdAt: epoch,
    );

    // A load still in flight would overwrite the project a test seeds.
    setUp(() => ProjectsService.instance.notifier.ready);

    /// Seeds [project], opens the panel over a route (saving pops it) and
    /// returns once it settled.
    Future<void> openPanel(WidgetTester tester, Project project) async {
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final home = Directory.systemTemp.createTempSync('claude_home');
      addTearDown(() => home.deleteSync(recursive: true));
      final catalog = RemoteModelCatalog(
        homeDirectory: home.path,
        codexHome: home.path,
        claudeCatalog: () async => null,
        observedModels: () async => const [],
        codexCatalog: () async => null,
        liteRtInstalled: () => false,
      );
      await tester.runAsync(() async {
        await catalog.load(AgentProvider.claude);
        await catalog.load(AgentProvider.codex);
      });
      ProjectsService.instance.notifier.updateState(
        ProjectsState(projects: [project], selectedProjectId: project.id),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MemberEnginePanel(
                      project: project,
                      member: member,
                      catalog: catalog,
                    ),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    MemberTuning? savedTuning() => ProjectsService
        .instance
        .notifier
        .data
        .projects
        .single
        .memberTuning[member.id];

    testWidgets('dejar de heredar y quitar todos guarda «ninguno», no hereda', (
      tester,
    ) async {
      await openPanel(
        tester,
        Project(
          id: 'p',
          name: 'keel-ui',
          purpose: '',
          workingDirectory: '/tmp/keel',
          profileIds: [member.id],
          createdAt: epoch,
        ),
      );

      await tester.tap(find.text('Usar los respaldos del agente'));
      await tester.pumpAndSettle();
      // Own list starts as a copy of the agent's.
      expect(find.text('Respaldo 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Quitar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(savedTuning()?.fallbackEngines, isNotNull);
      expect(savedTuning()?.fallbackEngines, isEmpty);
    });

    testWidgets('volver a heredar borra los respaldos propios del proyecto', (
      tester,
    ) async {
      await openPanel(
        tester,
        Project(
          id: 'p',
          name: 'keel-ui',
          purpose: '',
          workingDirectory: '/tmp/keel',
          profileIds: [member.id],
          memberTuning: const {
            'agent': MemberTuning(effort: 'high', fallbackEngines: []),
          },
          createdAt: epoch,
        ),
      );

      await tester.tap(find.text('Usar los respaldos del agente'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(savedTuning()?.effort, 'high');
      expect(savedTuning()?.fallbackEngines, isNull);
    });
  });

  testWidgets('OpenRouter normaliza modelo, carga catálogo y enlaza Secrets', (
    tester,
  ) async {
    final home = Directory.systemTemp.createTempSync('claude_home');
    addTearDown(() => home.deleteSync(recursive: true));
    final catalog = RemoteModelCatalog(
      resolveSecret: (_) async => 'token',
      client: MockClient(
        (_) async => http.Response(
          '{"data":[{"id":"openai/gpt-test","name":"GPT Test","supported_parameters":["tools"]}]}',
          200,
        ),
      ),
      homeDirectory: home.path,
      claudeCatalog: () async => null,
      observedModels: () async => const [],
    );
    // The panel opens on the member's Claude catalog, which reads the CLI's
    // files; real I/O does not advance under the fake clock, so load it for
    // real first or the refresh spinner never stops.
    await tester.runAsync(() => catalog.load(AgentProvider.claude));
    final epoch = DateTime(2026);
    final project = Project(
      id: 'p',
      name: 'nui-app',
      purpose: '',
      workingDirectory: '/tmp/nui',
      createdAt: epoch,
    );
    final member = AgentProfile(
      id: 'agent',
      name: 'resolver',
      role: 'resolver',
      systemPrompt: '',
      model: 'sonnet',
      effort: 'medium',
      createdAt: epoch,
    );

    await tester.pumpWidget(
      MaterialApp(
        // The widgets under test read AppLocalizations; without the
        // delegates `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MemberEnginePanel(
          project: project,
          member: member,
          catalog: catalog,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('El del agente (Claude)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OpenRouter').last);
    await tester.pumpAndSettle();

    expect(find.text('OPENROUTER_API_KEY'), findsOneWidget);
    expect(find.text('Configurar'), findsOneWidget);
    expect(find.textContaining('Auto · Normal'), findsOneWidget);
    await tester.tap(find.textContaining('Default de OpenRouter'));
    await tester.pumpAndSettle();
    expect(find.text('GPT Test'), findsOneWidget);
    await tester.tap(find.text('GPT Test'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'ID exacto del modelo'),
      'anthropic/claude-test',
    );
    await tester.pump();
    expect(find.textContaining('anthropic/claude-test'), findsWidgets);
  });

  testWidgets('Codex ofrece los modelos que lista su CLI', (tester) async {
    final catalog = RemoteModelCatalog(
      codexCatalog: () async =>
          '{"models":[{"slug":"gpt-6-sol","display_name":"GPT-6-Sol",'
          '"visibility":"list","priority":0}]}',
    );
    // File reads and the parsing isolate do not advance under the fake
    // clock of a widget test; warm the catalog for real first.
    await tester.runAsync(() => catalog.load(AgentProvider.codex));

    final epoch = DateTime(2026);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MemberEnginePanel(
          project: Project(
            id: 'p',
            name: 'keel-ui',
            purpose: '',
            workingDirectory: '/tmp/keel',
            createdAt: epoch,
          ),
          member: AgentProfile(
            id: 'agent',
            name: 'coder',
            role: 'implementador',
            systemPrompt: '',
            provider: AgentProvider.codex,
            model: kCodexDefaultModelAlias,
            effort: 'medium',
            createdAt: epoch,
          ),
          catalog: catalog,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('El del agente (El de tu config de codex)'));
    await tester.pumpAndSettle();

    expect(find.text('GPT-6-Sol'), findsWidgets);
  });
}
