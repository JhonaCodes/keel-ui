import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/modules/automode/model/automode_state.dart';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

void main() {
  testWidgets(
    'the desktop node reaching Automode before the UI does not break the dock that mounts it',
    (tester) async {
      KeelStore.instance = _MemoryStore();
      final service = ReactiveNotifier<AutomodeViewModel>(
        AutomodeViewModel.new,
      );

      // What DesktopNodeRuntime does at launch: it reaches the ViewModel
      // before any widget exists, so init() runs without a BuildContext.
      final automode = service.notifier;
      await tester.pump();

      // Then the dock mounts it, and reactive_notifier initializes it again
      // now that there is a context.
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ReactiveViewModelBuilder<AutomodeViewModel, AutomodeState>(
            viewmodel: automode,
            build: (state, viewModel, keep) =>
                Text('watchers: ${state.watchers.length}'),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('watchers: 0'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      if (!automode.isDisposed) automode.dispose();
    },
  );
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
