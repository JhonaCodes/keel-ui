import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_ui/src/modules/agent_profiles/ui/screen/agent_profile_form_screen.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  // A load still in flight would overwrite what a test saves.
  setUp(() => AgentProfilesService.instance.notifier.ready);

  testWidgets('registrar un agente guarda los motores de respaldo agregados', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final home = Directory.systemTemp.createTempSync('cli_home');
    addTearDown(() => home.deleteSync(recursive: true));
    final catalog = RemoteModelCatalog(
      homeDirectory: home.path,
      codexHome: home.path,
      codexCatalog: () async => null,
      claudeCatalog: () async => null,
      observedModels: () async => const [],
      liteRtInstalled: () => false,
    );
    await tester.runAsync(() => catalog.load(AgentProvider.claude));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Pushed, not the home route: saving pops the form.
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AgentProfileFormScreen(catalog: catalog),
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

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'Nombre (minúsculas, sin espacios, máx. 16)',
      ),
      'chain-agent',
    );
    await tester.tap(find.text('Agregar motor'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar'));
    await tester.pumpAndSettle();

    final saved = AgentProfilesService.instance.notifier.data.profiles
        .where((profile) => profile.name == 'chain-agent')
        .single;
    expect(saved.fallbackEngines, const [
      AgentEngine(
        provider: AgentProvider.claude,
        model: kDefaultClaudeModelAlias,
        effort: kDefaultEffortAlias,
      ),
    ]);
  });

  testWidgets('un perfil con el Haiku fechado de antes abre con su modelo, y '
      'al pasar a Codex no quedan modelos de Claude en la lista', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final home = Directory.systemTemp.createTempSync('cli_home');
    addTearDown(() => home.deleteSync(recursive: true));
    final catalog = RemoteModelCatalog(
      homeDirectory: home.path,
      codexHome: home.path,
      codexCatalog: () async => null,
      claudeCatalog: () async => null,
      observedModels: () async => ['claude-opus-5-5'],
    );
    // Real I/O does not advance under the fake clock of a widget test.
    await tester.runAsync(() => catalog.load(AgentProvider.claude));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AgentProfileFormScreen(
          catalog: catalog,
          initial: AgentProfile(
            id: 'agent',
            name: 'coder',
            role: 'implementador',
            systemPrompt: '',
            model: 'claude-haiku-4-5-20251001',
            effort: 'medium',
            createdAt: DateTime(2026),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Haiku 4.5'), findsOneWidget);
    await tester.tap(find.text('Haiku 4.5'));
    await tester.pumpAndSettle();
    expect(find.text('Opus 5.5'), findsWidgets);
    await tester.tap(find.text('Haiku 4.5').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Claude'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Codex').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('El de tu config de codex'));
    await tester.pumpAndSettle();

    expect(find.text('Opus 5.5'), findsNothing);
  });
}
