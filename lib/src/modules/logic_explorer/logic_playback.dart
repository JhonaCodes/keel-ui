import 'package:reactive_notifier/reactive_notifier.dart';
import 'simulation.dart';

/// Cursor over immutable execution results. Seeking never executes a step.
class LogicPlayback extends ViewModel<int> {
  LogicPlayback() : super(0);
  @override
  void init() {}
  LogicRun run = LogicRun();
  final breaks = <String>{};
  bool pauseOnError = true;
  int get last => run.frames.isEmpty ? 0 : run.frames.length - 1;
  List<String> get current => run.frames.elementAtOrNull(data) ?? const [];
  void reset(LogicRun value) {
    run = value;
    updateState(0);
  }

  void seek(int step) => updateState(step.clamp(0, last));
  bool advance() {
    seek(data + 1);
    return data < last &&
        !current.any(
          (id) =>
              breaks.contains(id) || (pauseOnError && run.errors.contains(id)),
        );
  }
}
