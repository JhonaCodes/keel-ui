import 'package:keel_ui/src/modules/agents/service/chat_actions.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';

/// Las acciones del chat de Keel AI acoplado: las mismas que un chat 1:1,
/// más el contexto. Si el chip «viendo» está puesto, el mensaje sale con una
/// línea que dice qué tenés abierto, así Keel AI entiende «esta sesión» o
/// «este workflow» sin que lo nombres. La línea queda a la vista en el hilo:
/// lo que el modelo recibe es lo mismo que vos ves.
class KeelAiDockActions extends LocalChatActions {
  const KeelAiDockActions();

  @override
  void sendMessage(
    String agentId,
    String text, {
    List<String> imagePaths = const [],
  }) {
    super.sendMessage(agentId, _withContext(text), imagePaths: imagePaths);
  }

  String _withContext(String text) {
    final dock = DockService.instance.notifier;
    final label = dock.contextLabel;
    if (!dock.data.withContext || label == null || text.trim().isEmpty) {
      return text;
    }
    return '$text\n\n[Viendo en Keel: $label]';
  }
}
