import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_fold_state.dart';

/// Recuerda qué tandas de herramientas abrió el usuario, en el hilo de una
/// sesión, en el chat 1:1 y en Keel AI. Vive fuera de los widgets porque el
/// hilo es una lista virtualizada: una fila que sale de la vista y vuelve
/// tiene que volver como la dejaron.
class ThreadFoldViewModel extends ViewModel<ThreadFoldState> {
  ThreadFoldViewModel() : super(const ThreadFoldState());

  @override
  void init() {}

  void toggle(String key) => transformState((state) => state.toggled(key));
}

mixin ThreadFoldService {
  static final ReactiveNotifier<ThreadFoldViewModel> instance =
      ReactiveNotifier<ThreadFoldViewModel>(ThreadFoldViewModel.new);
}
