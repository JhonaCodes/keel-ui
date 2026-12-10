import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// El anillo de la confianza: la pista entera y, encima, el arco de
/// [value] (0..1) desde arriba en el sentido del reloj. El número va como
/// texto encima, no acá.
class ConfidenceGaugePainter extends CustomPainter {
  const ConfidenceGaugePainter({
    required this.value,
    required this.color,
    required this.track,
  });

  final double value;
  final Color color;
  final Color track;

  /// El grosor del anillo, como fracción del lado.
  static const _thickness = 7 / 74;

  static final Paint _ring = Paint()..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * _thickness;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    _ring.strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, _ring..color = track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0.0, 1.0),
      false,
      _ring..color = color,
    );
  }

  @override
  bool shouldRepaint(ConfidenceGaugePainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.color != color ||
      oldDelegate.track != track;
}
