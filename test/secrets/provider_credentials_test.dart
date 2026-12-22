import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';

import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/modules/secrets/ui/screen/secrets_screen.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';

void main() {
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  testWidgets('Secrets ofrece las credenciales fijas de proveedores LLM', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(
        // The screen reads AppLocalizations; without the delegates
        // `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SecretsScreen(),
      ));
    await tester.pump();

    expect(find.text('OPENROUTER_API_KEY'), findsOneWidget);
    expect(find.text('OpenRouter'), findsOneWidget);
    expect(find.text('DEEPSEEK_API_KEY'), findsOneWidget);
    expect(find.text('DeepSeek'), findsOneWidget);
    expect(find.text('pendiente'), findsNWidgets(2));
    expect(find.text('Cargar valor'), findsNWidgets(2));
  });

  testWidgets('una clave configurada nunca muestra ni precarga su valor', (
    tester,
  ) async {
    const token = 'openrouter-sensitive-token';
    SecretsService.instance.notifier.createSecret(
      name: 'OPENROUTER_API_KEY',
      description: '',
      value: token,
    );
    await tester.pumpWidget(MaterialApp(
        // The screen reads AppLocalizations; without the delegates
        // `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SecretsScreen(),
      ));
    await tester.pump();

    expect(find.text('cargado · OpenRouter'), findsOneWidget);
    // One provider left to load: the one that has its key no longer asks.
    expect(find.text('Cargar valor'), findsOneWidget);
    expect(find.textContaining(token), findsNothing);

    // Editing it opens the form without the value.
    await tester.tap(find.byTooltip('Editar'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
    for (final field in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(field.controller.text, isNot(contains(token)));
    }
  });
}
