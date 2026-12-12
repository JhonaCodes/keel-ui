import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/rea/rea.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/modules/rea/ui/screen/rea_screen.dart';
import 'package:keel_ui/src/modules/rea/viewmodel/rea_viewmodel.dart';

/// La sección «Rea» muestra lo que keel_core compiló y sembró: cada tool
/// disponible del catálogo, las pendientes con su tarea, y el flujo del
/// workflow `rea` con sus cinco pasos.
void main() {
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  Future<void> abrir(WidgetTester tester) async {
    // Alto de sobra: la lista es perezosa y lo que no entra no se construye.
    tester.view.physicalSize = const Size(1200, 12000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await seedReaWorkflow();
    });
    ReaService.instance.notifier.refresh();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ReaScreen(),
      ),
    );
    await tester.pump();
  }

  testWidgets('muestra cada tool compilada de keel-rea', (tester) async {
    await abrir(tester);

    final available = kReaToolCatalog.where((tool) => tool.isAvailable);
    expect(available, hasLength(17));
    for (final tool in available) {
      expect(
        find.byKey(ValueKey('rea-tool-${tool.name}')),
        findsOneWidget,
        reason: tool.name,
      );
      expect(find.text(tool.purpose), findsOneWidget, reason: tool.name);
    }
    expect(find.text('Tools compiladas · 17'), findsOneWidget);
  });

  testWidgets('las pendientes dicen qué tarea las trae', (tester) async {
    await abrir(tester);

    for (final tool in kReaToolCatalog.where((tool) => !tool.isAvailable)) {
      final card = find.byKey(ValueKey('rea-tool-${tool.name}'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text(tool.taskRef)),
        findsOneWidget,
        reason: tool.name,
      );
    }
  });

  testWidgets('el flujo muestra los 5 pasos del workflow rea', (tester) async {
    await abrir(tester);

    for (final node in kReaWorkflowCapabilities) {
      expect(
        find.byKey(ValueKey('rea-flow-${node.id}')),
        findsOneWidget,
        reason: node.id,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('rea-flow')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith('rea-flow-'),
        ),
      ),
      findsNWidgets(5),
    );
    expect(find.text('Después de: Implementar'), findsOneWidget);
    expect(
      find.text('rea está registrado; edítalo en Procesos'),
      findsOneWidget,
    );
  });
}
