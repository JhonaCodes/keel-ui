import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_run.dart';

/// Un tramo del cuerpo de un mensaje, en el orden en que el modelo lo
/// emitió: texto y tandas de herramientas intercaladas. Las ediciones de
/// archivo no van acá: van a la tarjeta de cambios del mensaje o del paso.
///
/// Transitorio: lo arma el ViewModel del hilo y no se serializa.
sealed class MessageBodyPart {
  const MessageBodyPart();
}

/// Un tramo de prosa, en markdown.
final class MessageTextPart extends MessageBodyPart {
  const MessageTextPart(this.text);

  final String text;

  MessageTextPart copyWith({String? text}) =>
      MessageTextPart(text ?? this.text);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MessageTextPart && text == other.text;

  @override
  int get hashCode => text.hashCode;
}

/// Las llamadas seguidas entre dos tramos de texto.
final class MessageToolRunPart extends MessageBodyPart {
  const MessageToolRunPart(this.run);

  final ThreadToolRun run;

  MessageToolRunPart copyWith({ThreadToolRun? run}) =>
      MessageToolRunPart(run ?? this.run);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MessageToolRunPart && run == other.run;

  @override
  int get hashCode => run.hashCode;
}
