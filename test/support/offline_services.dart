import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/model_catalog_state.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/model_catalog_viewmodel.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

/// Moves the background polling of [viewmodel] to a stopped clock when the
/// test ends.
///
/// Some services read the machine as soon as a widget listens to them (plan
/// usage, Laya) and keep a periodic timer for the whole life of the app. In a
/// test that timer belongs to the test that built the widget, which fails for
/// leaving it pending. Running `init` again replaces the timer with one that
/// never fires. Not `dispose`: the service is a singleton and the next test
/// needs it alive.
///
/// Call it from the body of the test: a tear down registered in `setUp` runs
/// after the check for pending timers.
void freezeAfterTest(ViewModel<Object?> Function() viewmodel) =>
    addTearDown(() => FakeAsync().run((_) => viewmodel().init()));

/// Fills the app's model catalog with the options Keel ships with, so a
/// picker never asks the CLIs installed on the machine running the test.
void seedOfflineModelCatalog() {
  final now = DateTime.now();
  ModelCatalogService.instance.notifier.updateState(
    ModelCatalogState(
      options: {
        for (final provider in AgentProvider.values)
          provider: modelOptionsFor(provider),
      },
      loadedAt: {for (final provider in AgentProvider.values) provider: now},
    ),
  );
}
