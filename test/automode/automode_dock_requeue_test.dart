import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/automode/ui/automode_dock_view.dart';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';

void main() {
  testWidgets('a stopped ticket goes back to the queue from the dock', (
    tester,
  ) async {
    KeelStore.instance = _MemoryStore();
    final automode = AutomodeService.instance.notifier;
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox(width: 320, child: AutomodeDockView())),
      ),
    );
    await tester.pump();
    automode.updateState(
      automode.data.copyWith(
        watchers: const [
          AutomodeWatcher(
            id: 'w',
            source: TicketSource.linear,
            keelProjectId: 'p1',
            linearTeam: 'Development',
          ),
        ],
        tickets: [
          AutomodeTicket(
            id: 'w:NUI-1',
            watcherId: 'w',
            source: TicketSource.linear,
            key: 'NUI-1',
            title: 'Cancelled right after it started',
            body: '',
            url: 'https://linear.app/x/issue/NUI-1',
            labels: const [],
            detectedAt: DateTime(2026, 12, 18),
            status: AutomodeTicketStatus.started,
            startedAt: DateTime(2026, 12, 18),
            keelAiAgentId: 'old',
          ),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('Stopped, no PR detected'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    expect(find.textContaining('Awaiting PR'), findsNothing);

    await tester.tap(find.byTooltip('Back to queue'));
    await tester.pump();

    expect(find.text('Queued'), findsOneWidget);
    expect(find.text('Stopped, no PR detected'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    if (!automode.isDisposed) automode.dispose();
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
