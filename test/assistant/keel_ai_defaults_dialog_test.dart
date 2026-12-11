import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/assistant/repository/keel_ai_defaults_store.dart';
import 'package:keel_ui/src/modules/assistant/ui/widget/keel_ai_defaults_dialog.dart';

void main() {
  testWidgets('guarda un modelo del catálogo y un esfuerzo permitido', (
    tester,
  ) async {
    final saves = <KeelAiDefaults>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => KeelAiDefaultsDialog(
                  initial: (
                    provider: AgentProvider.claude,
                    model: 'sonnet',
                    effort: 'medium',
                  ),
                  providers: () async => [
                    AgentProvider.claude,
                    AgentProvider.codex,
                  ],
                  models: (provider) async => switch (provider) {
                    AgentProvider.codex => const [
                      kCodexDefaultModelOption,
                      AgentModelOption(
                        alias: 'actual-model',
                        label: 'Catalog model',
                        efforts: ['high', 'ultra'],
                        defaultEffort: 'high',
                      ),
                    ],
                    _ => kClaudeModelOptions,
                  },
                  onSave: (defaults) async => saves.add(defaults),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<AgentProvider>));
    await tester.pumpAndSettle();
    expect(find.text('DeepSeek'), findsNothing);
    await tester.tap(find.text('Codex').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('Sonnet'), findsNothing);
    await tester.tap(find.text('Catalog model').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Normal'), findsNothing);
    await tester.tap(find.text('Ultra').last);
    await tester.pumpAndSettle();
    expect(saves, isEmpty);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saves, [
      (provider: AgentProvider.codex, model: 'actual-model', effort: 'ultra'),
    ]);
    expect(find.byType(KeelAiDefaultsDialog), findsNothing);
  });
}
