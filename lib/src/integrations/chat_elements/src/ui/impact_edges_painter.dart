import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/impact_graph_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// Las aristas de «Dónde impacta», y solo ellas: los nodos son widgets encima
/// de esto, para que su texto se corte con «…» como cualquier otro texto.
///
/// La geometría llega hecha en [ImpactGraphLayout]: el pintor no decide dónde
/// va nada, recorre las curvas y les pone la punta. La que trae una falla va
/// en rojo y punteada.
class ImpactEdgesPainter extends CustomPainter {
  const ImpactEdgesPainter({required this.curves});

  final List<ImpactEdgeCurve> curves;

  static const _dash = (4.0, 3.0);
  static const _arrowLength = 7.0;
  static const _arrowHalfWidth = 3.5;

  static final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  static final _fill = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    for (final curve in curves) {
      final color = curve.failing ? AppColors.removed : ThreadTones.graphEdge;
      final path = Path()
        ..moveTo(curve.start.dx, curve.start.dy)
        ..cubicTo(
          curve.control1.dx,
          curve.control1.dy,
          curve.control2.dx,
          curve.control2.dy,
          curve.end.dx,
          curve.end.dy,
        );
      _stroke.color = color;
      if (curve.failing) {
        _strokeDashed(canvas, path);
      } else {
        canvas.drawPath(path, _stroke);
      }
      // La curva entra horizontal al destino (su segundo control está a la
      // altura del final), así que la punta siempre mira a la derecha.
      canvas.drawPath(
        Path()
          ..moveTo(curve.end.dx - _arrowLength, curve.end.dy - _arrowHalfWidth)
          ..lineTo(curve.end.dx, curve.end.dy)
          ..lineTo(curve.end.dx - _arrowLength, curve.end.dy + _arrowHalfWidth)
          ..close(),
        _fill..color = color,
      );
    }
  }

  void _strokeDashed(Canvas canvas, Path path) {
    final period = _dash.$1 + _dash.$2;
    for (final metric in path.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += period) {
        canvas.drawPath(
          metric.extractPath(start, math.min(start + _dash.$1, metric.length)),
          _stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(ImpactEdgesPainter old) => !listEquals(old.curves, curves);
}
