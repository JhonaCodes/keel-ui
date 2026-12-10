import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/thread/timeline_rail.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/thread_timeline_presentation.dart';

/// El marco de una fila de la línea de tiempo: el riel a la izquierda (el
/// punto del paso en su cabeza, la línea que baja hasta la fila siguiente)
/// y el contenido a la derecha. La conversación fuera de un paso va sin
/// riel, a todo el ancho.
///
/// La línea se pinta detrás de la fila entera, aire de abajo incluido: así
/// llega sin cortes de un paso al siguiente aunque cada fila se arme por su
/// lado.
class TimelineRowFrame extends StatelessWidget {
  const TimelineRowFrame({super.key, required this.rail, required this.child});

  final TimelineRail rail;
  final Widget child;

  static const railWidth = 22.0;
  static const railGap = 10.0;
  static const _dotSize = 12.0;
  static const _dotTop = 3.0;
  static const _lineGap = 4.0;
  static const _stepGap = 18.0;
  static const _rowGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final gap = rail.endsStep ? _stepGap : _rowGap;
    if (!rail.isRailed) {
      return Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: child,
      );
    }
    final dot = rail.dot;
    return Stack(
      children: [
        if (rail.continues)
          Positioned(
            left: (railWidth - 1) / 2,
            width: 1,
            top: dot == null ? 0 : _dotTop + _dotSize + _lineGap,
            bottom: 0,
            child: const ColoredBox(color: AppColors.rule),
          ),
        if (dot != null)
          Positioned(
            left: (railWidth - _dotSize) / 2,
            top: _dotTop,
            width: _dotSize,
            height: _dotSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dot.dotFill,
                shape: .circle,
                border: Border.fromBorderSide(dot.dotRing),
                boxShadow: dot.dotHalo,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(left: railWidth + railGap, bottom: gap),
          child: child,
        ),
      ],
    );
  }
}
