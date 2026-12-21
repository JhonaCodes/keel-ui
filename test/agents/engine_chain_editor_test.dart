import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/engine_chain_editor.dart';

void main() {
  testWidgets('agregar, bajar y quitar motores deja la cadena en ese orden', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final home = Directory.systemTemp.createTempSync('engine_chain_home');
    addTearDown(() => home.deleteSync(recursive: true));
    final catalog = RemoteModelCatalog(
      homeDirectory: home.path,
      codexHome: home.path,
      claudeCatalog: () async => null,
      observedModels: () async => const [],
      codexCatalog: () async => null,
      liteRtInstalled: () => false,
    );
    // Real I/O does not advance under the fake clock of a widget test.
    await tester.runAsync(() async {
      await catalog.load(AgentProvider.claude);
      await catalog.load(AgentProvider.codex);
    });

    const opus = AgentEngine(
      provider: AgentProvider.claude,
      model: 'opus',
      effort: 'high',
    );
    final codex = AgentEngine(
      provider: AgentProvider.codex,
      model: defaultModelFor(AgentProvider.codex),
      effort: kDefaultEffortAlias,
    );
    var engines = <AgentEngine>[opus, codex];

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) => EngineChainEditor(
                engines: engines,
                catalog: catalog,
                onChanged: (next) => setState(() => engines = next),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agregar motor'));
    await tester.pumpAndSettle();
    expect(engines, [
      opus,
      codex,
      const AgentEngine(
        provider: AgentProvider.claude,
        model: kDefaultClaudeModelAlias,
        effort: kDefaultEffortAlias,
      ),
    ]);

    await tester.tap(find.byTooltip('Bajar').first);
    await tester.pumpAndSettle();
    expect(engines.take(2), [codex, opus]);

    await tester.tap(find.byTooltip('Quitar').last);
    await tester.pumpAndSettle();
    expect(engines, [codex, opus]);
    expect(find.text('Respaldo 1'), findsOneWidget);
    expect(find.text('Respaldo 2'), findsOneWidget);
    expect(find.text('Respaldo 3'), findsNothing);
  });
}
