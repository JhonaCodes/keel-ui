// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/modules/logic_explorer/history.dart';
import 'package:keel_ui/src/modules/logic_explorer/logic_explorer_screen.dart';
import 'package:keel_ui/src/modules/logic_explorer/logic_playback.dart';
import 'package:keel_ui/src/modules/logic_explorer/simulation.dart';

void main() {
  final h = LogicHistory.example();
  LogicRun compute(int amount, {int revision = 1, bool budget = true}) =>
      LogicRun.simulate(h.versions[revision], {
        'amount': amount,
        'hasBudget': budget,
      });
  test(
    'Strict threshold, funds, parallel notifications and changed approval',
    () {
      expect(compute(5000).frames[3], ['chief']);
      expect(compute(5001).frames[3], ['management']);
      expect(compute(8400).frames[3], ['management']);
      expect(compute(8400, revision: 2).frames[3], ['chief']);
      expect(compute(8400, budget: false).frames.last, ['return']);
      expect(compute(8400).frames.last, ['history', 'mail']);
      expect(compute(8400).warning, isEmpty);
    },
  );
  test('No dynamic evaluation or guessed branch', () {
    expect(evaluate('something()', {'something()': true}), isNull);
    expect(LogicRun.simulate(h.latest, {}).frames.last, ['budget']);
  });
  test('Breakpoints and backward seeking preserve frames', () {
    final p = LogicPlayback();
    final run = compute(5001);
    p.reset(run);
    p.breaks.add('limit');
    expect(p.advance(), isTrue);
    expect(p.advance(), isFalse);
    expect(p.current, ['limit']);
    p.seek(0);
    expect(p.current, ['purchase']);
    expect(p.run, same(run));
    p.dispose();
  });
  testWidgets('Revision navigation and simulation are independent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1340, 920));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: LogicExplorerScreen(
          workspaceId: 'a',
          projectId: 'b',
          root: '/test',
          projectName: 'Demo',
          example: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vigente'), findsOneWidget);
    expect(find.textContaining('Gerencia → Jefe de área'), findsOneWidget);
    await tester.tap(find.byTooltip('Anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Ir al último'), findsOneWidget);
    await tester.tap(find.text('Simular'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reproducir'));
    await tester.pumpAndSettle();
    expect(find.text('6/6'), findsOneWidget);
    await tester.tap(find.byTooltip('Paso anterior'));
    await tester.pumpAndSettle();
    expect(find.text('5/6'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Historial'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Simulación local guardada'), findsOneWidget);
    await tester.tap(find.byTooltip('Lista de reglas · Alt+L'));
    await tester.pumpAndSettle();
    expect(find.text('Lista de reglas · 9 nodos'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver al lienzo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simular'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ir al último'));
    await tester.pumpAndSettle();
    expect(find.text('Vigente'), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(560, 650));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
