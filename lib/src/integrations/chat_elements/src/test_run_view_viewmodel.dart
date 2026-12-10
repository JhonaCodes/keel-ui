import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_filter.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_view_state.dart';

/// Lo que el usuario eligió en cada tarjeta de corrida de tests (filtro,
/// archivos abiertos, «ver todos»), en todos los chats: sesiones, 1:1 y
/// Keel AI.
class TestRunViewViewModel extends ViewModel<TestRunViewState> {
  TestRunViewViewModel() : super(const TestRunViewState());

  @override
  void init() {}

  void selectFilter(String runId, TestRunFilter filter) =>
      transformState((state) => state.withFilter(runId, filter));

  void toggleFile(String runId, String file) =>
      transformState((state) => state.withFileToggled(runId, file));

  void showAllFiles(String runId) =>
      transformState((state) => state.showingAllFiles(runId));

  void showAllTests(String runId, String file) =>
      transformState((state) => state.showingAllTests(runId, file));
}

mixin TestRunViewService {
  static final ReactiveNotifier<TestRunViewViewModel> instance =
      ReactiveNotifier<TestRunViewViewModel>(TestRunViewViewModel.new);
}
