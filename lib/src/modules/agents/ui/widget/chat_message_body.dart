import 'package:flutter/material.dart';

import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_image_attachments.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';

/// The rendered contents of a chat message — the turn's text and tool calls
/// in the order the model emitted them. Shared by the 1:1 agent bubble, Keel
/// AI and the session thread, which differ in their chrome, not their body.
///
/// The order lives in the view model ([MessageBodyPart]), once: prose, then
/// the run of tools it used, then prose again — never all the text first and
/// the activity dumped at the end. File edits are not here: they go to the
/// «changes» card of the message or of the step.
///
/// Applies to EVERY message, yours included: a prompt written in markdown
/// reads as markdown, not as a wall of `#` and `**`.
class ChatMessageBody extends StatelessWidget {
  const ChatMessageBody({
    super.key,
    required this.message,
    required this.parts,
    required this.foreground,
    required this.fontScale,
    this.fontSize = 14,
    this.changes,
  });

  final ChatMessage message;
  final List<MessageBodyPart> parts;
  final Color foreground;
  final double fontScale;

  /// El tamaño del texto antes de la escala del usuario: 14 en el chat, 13
  /// en el hilo de la sesión y en la columna angosta de Keel AI.
  final double fontSize;

  /// Los archivos que cambió este mensaje, para el pie de una referencia
  /// abierta en un chat. Null en el hilo de una sesión: ahí valen los de
  /// toda la sesión, que pone el hilo.
  final List<ThreadFileChange>? changes;

  @override
  Widget build(BuildContext context) {
    final base = fontSize * fontScale;

    return Column(
      crossAxisAlignment: .start,
      children: [
        // Above the text: what you attached is what you were talking about.
        ChatImageAttachments(paths: message.imagePaths),
        ...parts.indexed.map(
          (entry) => switch (entry) {
            // Lo que escribe un agente puede nombrar archivos y símbolos que
            // se abren ahí mismo; lo tuyo es tu pedido, no se resuelve.
            (final index, MessageTextPart(:final text))
                when message.role == ChatRole.assistant =>
              CodeReferencePart(
                messageId: message.id,
                partIndex: index,
                changes: changes,
                child: MarkdownText(text, color: foreground, fontSize: base),
              ),
            (_, MessageTextPart(:final text)) => CodeReferenceScope(
              context: null,
              child: MarkdownText(text, color: foreground, fontSize: base),
            ),
            (_, MessageToolRunPart(:final run)) => ToolCallRun(run: run),
          },
        ),
      ],
    );
  }
}
