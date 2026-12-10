import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';

/// Una línea de un paso, en el orden en que pasó: texto y herramientas
/// intercalados. Las ediciones de archivo no van acá: van a los cambios del
/// paso. Transitorio: no se serializa.
sealed class ThreadStepItem {
  const ThreadStepItem({required this.messageId});

  /// El mensaje del que sale, para apuntarle (copiar referencia, reintentar).
  final String messageId;
}

/// Un tramo de texto: lo que escribió el agente, lo que pidió el usuario o
/// un error del turno, según [role].
final class ThreadStepText extends ThreadStepItem {
  const ThreadStepText({
    required super.messageId,
    required this.role,
    required this.text,
    required this.at,
    this.author,
  });

  final ChatRole role;
  final String text;
  final DateTime at;

  /// Null en un mensaje del usuario o de un autor que ya no existe.
  final ThreadAgentBadge? author;

  ThreadStepText copyWith({
    String? messageId,
    ChatRole? role,
    String? text,
    DateTime? at,
    ThreadAgentBadge? author,
  }) => ThreadStepText(
    messageId: messageId ?? this.messageId,
    role: role ?? this.role,
    text: text ?? this.text,
    at: at ?? this.at,
    author: author ?? this.author,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadStepText &&
          messageId == other.messageId &&
          role == other.role &&
          text == other.text &&
          at == other.at &&
          author == other.author;

  @override
  int get hashCode => Object.hash(messageId, role, text, at, author);
}

/// Una llamada a herramienta, en su lugar.
final class ThreadStepTool extends ThreadStepItem {
  const ThreadStepTool({required super.messageId, required this.row});

  final ThreadToolRow row;

  ThreadStepTool copyWith({String? messageId, ThreadToolRow? row}) =>
      ThreadStepTool(
        messageId: messageId ?? this.messageId,
        row: row ?? this.row,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadStepTool &&
          messageId == other.messageId &&
          row == other.row;

  @override
  int get hashCode => Object.hash(messageId, row);
}
