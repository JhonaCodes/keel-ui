import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/message_block.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/modules/secrets/service/secrets_store.dart';
import 'package:keel_core/modules/tool_suggestions/service/tool_suggestions_store.dart';
import 'package:keel_core/modules/tools/service/tools_store.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/tools/ui/screen/tool_suggestions_screen.dart';

const _reads = 'git status --short; git log --oneline -1';
const _writes = 'make build; npm run lint';

ToolSuggestionsStore get _store => ToolSuggestionsStore.instance;

void main() {
  final folder = Directory.systemTemp.createTempSync('suggestions');

  setUpAll(() async {
    KeelStore.instance = _MemoryStore();
    Process.runSync('git', ['init', '-q'], workingDirectory: folder.path);
    File('${folder.path}/new.txt').writeAsStringSync('x');
    await Future.wait([
      _store.ready,
      ProjectsStore.instance.ready,
      ToolsStore.instance.ready,
      SecretsStore.instance.ready,
    ]);
    final now = DateTime(2026);
    ProjectsStore.instance.updateSilently(
      ProjectsState(
        selectedProjectId: 'p1',
        projects: [
          Project(
            id: 'p1',
            name: 'shop',
            purpose: '',
            workingDirectory: folder.path,
            createdAt: now,
            sessions: [
              for (final command in [_reads, _writes])
                for (var index = 0; index < 12; index++)
                  Session(
                    id: '$command$index',
                    title: '',
                    createdAt: now,
                    messages: [
                      ChatMessage.fromBlocks(
                        role: ChatRole.assistant,
                        timestamp: now,
                        blocks: [
                          MessageToolBlock.started(
                            name: 'Bash',
                            input: {'command': command},
                            startedAt: now,
                          ),
                        ],
                      ),
                    ],
                  ),
            ],
          ),
        ],
      ),
    );
  });

  tearDownAll(() => folder.deleteSync(recursive: true));

  /// Scans and processes run outside the fake clock of the test.
  Future<void> settle(WidgetTester tester, bool Function() done) async {
    for (var turn = 0; turn < 100 && !done(); turn++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  bool shows(String text) => find.textContaining(text).evaluate().isNotEmpty;

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ToolSuggestionsScreen(),
      ),
    );
    await settle(tester, () => shows('Keel looked at'));
  }

  testWidgets('tries a draft that reads, and not one that makes changes', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('only reads'), findsOneWidget);
    expect(find.text('makes changes'), findsOneWidget);
    expect(find.textContaining('12 times in 12 sessions'), findsNWidgets(2));

    await tester.tap(find.text('git-status-log'));
    await tester.pumpAndSettle();
    // In the real zone: the process and its deadline need the real clock.
    await tester.runAsync(() => tester.tap(find.text('Try in shop')));
    await settle(tester, () => shows('?? new.txt'));
    expect(find.textContaining('?? new.txt'), findsOneWidget);

    await tester.tap(find.text('make-npm-run-lint'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Try in'), findsNothing);
    expect(find.textContaining('Keel does not try it'), findsOneWidget);
  });

  testWidgets('creates the tool only from the form', (tester) async {
    await open(tester);
    final create = find.text('Create tool').first;
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(TextField, 'git-status-log'),
      findsOneWidget,
      reason: 'the form opens with the draft',
    );
    await tester.tapAt(const Offset(10, 450));
    await tester.pumpAndSettle();
    expect(ToolsStore.instance.data.tools, isEmpty);
    expect(_store.data.suggestions, hasLength(2), reason: 'nothing decided');

    await tester.tap(create);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register'));
    await settle(tester, () => _store.data.suggestions.length == 1);
    expect(ToolsStore.instance.data.tools.single.name, 'git-status-log');
    expect(find.text('git-status-log'), findsNothing);
  });

  testWidgets('a dismissed one does not come back', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Dismiss'));
    await settle(tester, () => _store.data.suggestions.isEmpty);
    await tester.runAsync(_store.scan);
    await tester.pumpAndSettle();
    expect(find.text('Nothing repeats enough yet'), findsOneWidget);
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
