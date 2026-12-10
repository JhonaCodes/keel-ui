import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';

/// Un turno que falló, dicho en línea con el hilo: «Claude stopped
/// answering: …» sobre el contenedor de error, ancho completo, y debajo lo
/// que se puede hacer al respecto («Retry»).
///
/// No es una burbuja más: ocupa todo el ancho porque corta la conversación,
/// y lleva sus salidas a mano para que no haya que reescribir el pedido.
class ChatErrorLine extends StatelessWidget {
  const ChatErrorLine({
    super.key,
    required this.text,
    this.actions = const [],
    this.fontScale = 1,
  });

  final String text;

  /// Las salidas, normalmente [ChatErrorLineButton]s.
  final List<Widget> actions;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          MarkdownText(
            text,
            color: scheme.onErrorContainer,
            fontSize: 12.5 * fontScale,
          ),
          if (actions.isNotEmpty)
            Wrap(spacing: 8, runSpacing: 6, children: actions),
        ],
      ),
    );
  }
}

/// Una salida de la línea de error: píldora con borde, tinta plena.
class ChatErrorLineButton extends StatelessWidget {
  const ChatErrorLineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.userBubbleBorder),
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}
