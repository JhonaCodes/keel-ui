import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/rules/model/rule.dart';
import 'package:keel_core/modules/rules/service/rules_store.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/rules/ui/screen/rule_form_screen.dart';
import 'package:keel_ui/src/modules/workflows/ui/widget/step_context_field.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

const _step = WorkflowCapability(
  id: 'design',
  title: 'Design',
  instruction: 'x',
  role: 'dev',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    KeelStore.instance = _MemoryStore();
    await RulesStore.instance.ready;
    RulesStore.instance.createRule(name: 'sql-guide', content: 'Text');
  });

  testWidgets('a step says it takes its agent\'s context until it declares '
      'its own', (tester) async {
    var step = _step;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: StepContextField(
              step: step,
              onChanged: (value) => setState(() => step = value),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Uses the skills and tools of its agent'), findsOneWidget);

    await tester.tap(find.text('Context of this step'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'sql-guide'));
    await tester.pumpAndSettle();

    expect(step.ruleNames, ['sql-guide']);
    expect(find.text('0 skills · 1 rule · 0 tools'), findsOneWidget);
  });

  testWidgets('a rule by files asks for its files and is saved with them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rule = RulesStore.instance.data.rules.single;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RuleFormScreen(initial: rule),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Files'), findsNothing);

    await tester.tap(find.text('By files'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('al menos un patrón'),
      findsOneWidget,
      reason: 'it would never apply',
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Files'),
      '*.sql, migrations/**',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = RulesStore.instance.data.rules.single;
    expect(saved.activation, RuleActivation.byFiles);
    expect(saved.globs, ['*.sql', 'migrations/**']);
  });
}

class _MemoryStore implements KeelStore {
  final Map<String, Map<String, dynamic>> records = {};

  @override
  Future<void> put(String key, Map<String, dynamic> data) async =>
      records[key] = data;

  @override
  Future<Map<String, dynamic>?> get(String key) async => records[key];

  @override
  Future<void> delete(String key) async => records.remove(key);

  @override
  Future<List<Map<String, dynamic>>> getAllWithPrefix(String prefix) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) entry.value,
  ];

  @override
  Future<List<({String key, Map<String, dynamic> data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) (key: entry.key, data: entry.value),
  ];

  @override
  Future<void> replaceAllWithPrefix(
    String prefix,
    List<Map<String, dynamic>> items,
  ) async {
    records.removeWhere((key, _) => key.startsWith(prefix));
    for (final item in items) {
      records['$prefix${item['id']}'] = item;
    }
  }
}
