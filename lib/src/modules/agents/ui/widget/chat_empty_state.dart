import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Una conversación vacía: un título, una línea de contexto y tres
/// sugerencias que, al tocarlas, llenan el compositor —no lo envían: lo
/// dejan listo para que lo ajustes—.
///
/// Va centrado en el alto y alineado a la izquierda, como el resto del hilo.
class ChatEmptyState extends StatelessWidget {
  const ChatEmptyState({
    super.key,
    required this.title,
    required this.contextLine,
    required this.suggestions,
    required this.onSuggestion,
  });

  final String title;
  final String contextLine;
  final List<String> suggestions;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                contextLine,
                style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
              ),
            ),
            for (final suggestion in suggestions)
              ChatSuggestionButton(
                text: suggestion,
                onPressed: () => onSuggestion(suggestion),
              ),
          ],
        ),
      ),
    );
  }
}

/// Una sugerencia: renglón con borde, radio 12, que se aclara al pasar.
class ChatSuggestionButton extends StatelessWidget {
  const ChatSuggestionButton({
    super.key,
    required this.text,
    required this.onPressed,
  });

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.rule),
    );

    return Material(
      // Transparente y no `transparency`: este tipo de Material no pinta el
      // borde de su forma.
      color: Colors.transparent,
      shape: shape,
      child: InkWell(
        onTap: onPressed,
        customBorder: shape,
        hoverColor: AppColors.raise,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}
