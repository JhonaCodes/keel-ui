import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un aviso de Keel en el hilo («no pudo activar entregar», «el turno se
/// cortó al cerrar la app»): un recuadro en latón con qué pasó y qué hacer,
/// y no un texto gris suelto que se confunde con lo que dijo un agente.
class ThreadNoticeBox extends StatelessWidget {
  const ThreadNoticeBox({super.key, required this.text, this.fontScale = 1});

  final String text;
  final double fontScale;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: ShapeDecoration(
      color: TimelineTones.noticeWash,
      shape: AppRadius.control.smoothBorder(
        side: BorderSide(color: TimelineTones.noticeEdge),
      ),
    ),
    child: Row(
      crossAxisAlignment: .start,
      spacing: 10,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.warning_amber_rounded,
            size: 14 * fontScale,
            color: AppColors.brass,
          ),
        ),
        Expanded(
          child: MarkdownText(
            text,
            color: AppColors.ink,
            fontSize: 12 * fontScale,
          ),
        ),
      ],
    ),
  );
}
