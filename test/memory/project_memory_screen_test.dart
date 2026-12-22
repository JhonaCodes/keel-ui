import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/memory/model/project_memory.dart';
import 'package:keel_core/modules/memory/service/memories_store.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/memory/ui/screen/project_memory_screen.dart';

final _project = Project(
  id: 'p1',
  name: 'shop',
  purpose: '',
  workingDirectory: '/tmp',
  profileIds: const [],
  workflowIds: const [],
  createdAt: DateTime(2026),
);

MemoriesStore get _store => MemoriesStore.instance;

void main() {
  setUpAll(() async {
    KeelStore.instance = _MemoryStore();
    await _store.ready;
  });

  setUp(() async {
    await _store.forgetProject('p1');
    await _store.remember(
      projectId: 'p1',
      name: 'deploy-day',
      description: 'Deploys go out on Tuesday',
      content: 'Monday is the accounting close.',
      kind: MemoryKind.decision,
      author: 'dev',
    );
    await _store.remember(
      projectId: 'other',
      name: 'not-mine',
      description: 'Of another project',
      content: 'x',
    );
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProjectMemoryScreen(project: _project),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows what this project remembers, with who wrote it', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('deploy-day'), findsOneWidget);
    expect(find.text('not-mine'), findsNothing);
    await tester.tap(find.text('deploy-day'));
    await tester.pumpAndSettle();
    expect(find.textContaining('accounting close'), findsOneWidget);
    expect(find.textContaining('@dev'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.textContaining('@dev')).dy,
      lessThan(400),
      reason: 'a short text does not push its author out of sight',
    );
  });

  testWidgets('forgets a memory only after confirming', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Delete').first);
    await tester.pumpAndSettle();
    expect(find.text('Forget this memory?'), findsOneWidget);
    expect(_store.memoriesOf('p1'), hasLength(1));
  });

  testWidgets('a new memory never replaces one with its name', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('New memory'));
    await tester.pumpAndSettle();
    Future<void> fill(String label, String text) =>
        tester.enterText(find.widgetWithText(TextField, label), text);
    await fill('Name', 'Deploy Day');
    await fill('What it says, in one line', 'Other');
    await fill('Text', 'Other text');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ya hay una memoria'), findsOneWidget);

    await fill('Name', 'Second');
    await tester.tap(find.text('Save'));
    // The store loaded outside the test's fake clock, and saving waits for it.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('New memory'), findsNothing, reason: 'the form closed');
    expect(
      _store.memoriesOf('p1').map((memory) => memory.name),
      unorderedEquals(['deploy-day', 'second']),
    );
    expect(
      _store.memoriesOf('p1').firstWhere((m) => m.name == 'deploy-day').content,
      'Monday is the accounting close.',
    );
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
