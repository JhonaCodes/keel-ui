import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Lo que una herramienta dejó hecho, como una ficha «✓ texto»: «Updated
/// agent con-app-preaudit · Opus 5.5 · High».
///
/// Es una nota de la app, no algo que dijo el modelo: por eso va en una
/// ficha baja con el tilde verde y no como un párrafo más de la respuesta.
class ChatToolResultChip extends StatelessWidget {
  const ChatToolResultChip({
    super.key,
    required this.text,
    required this.background,
    this.fontScale = 1,
  });

  final String text;

  /// Un paso más oscuro que lo que la rodea: el fondo de la sesión sobre un
  /// panel, el panel sobre el fondo de la sesión.
  final Color background;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final size = 12 * fontScale;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 7,
          children: [
            Text(
              '✓',
              style: TextStyle(fontSize: size, color: AppColors.added),
            ),
            Flexible(
              child: Text(
                text,
                style: TextStyle(fontSize: size, color: AppColors.inkSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
