import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_presentation.dart';

/// Las aristas de un flowchart, y solo ellas: los nodos, los textos de las
/// aristas y los grupos son widgets encima o debajo de esto.
///
/// La geometría llega hecha en [FlowchartLayout]: el pintor recorre los
/// tramos y les pone la punta en la dirección en que entra el último.
class FlowchartEdgesPainter extends CustomPainter {
  const FlowchartEdgesPainter({required this.routes});

  final List<FlowchartEdgeRoute> routes;

  static const _dash = (3.0, 3.0);
  static const _arrowLength = 7.0;
  static const _arrowHalfWidth = 3.5;

  static final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  static final _fill = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    for (final route in routes) {
      final segments = route.segments;
      if (segments.isEmpty) continue;
      _stroke
        ..color = route.stroke.color
        ..strokeWidth = route.stroke.width;
      _fill.color = route.stroke.color;
      final path = Path()
        ..moveTo(segments.first.start.dx, segments.first.start.dy);
      for (final segment in segments) {
        path.cubicTo(
          segment.control1.dx,
          segment.control1.dy,
          segment.control2.dx,
          segment.control2.dy,
          segment.end.dx,
          segment.end.dy,
        );
      }
      if (route.stroke.isDashed) {
        _strokeDashed(canvas, path);
      } else {
        canvas.drawPath(path, _stroke);
      }
      final last = segments.last;
      final first = segments.first;
      if (route.hasArrow) {
        _drawArrow(
          canvas,
          last.end,
          _heading(last.control2, last.start, last.end),
        );
      }
      if (route.hasStartArrow) {
        _drawArrow(
          canvas,
          first.start,
          _heading(first.control1, first.end, first.start),
        );
      }
    }
  }

  /// Hacia dónde apunta la curva al llegar a [tip]: desde su último punto
  /// de control, o desde el otro extremo si el control cae encima.
  static Offset _heading(Offset control, Offset otherEnd, Offset tip) {
    final fromControl = tip - control;
    final direction = fromControl.distance > 0.5 ? fromControl : tip - otherEnd;
    return direction.distance == 0
        ? const Offset(0, 1)
        : direction / direction.distance;
  }

  void _drawArrow(Canvas canvas, Offset tip, Offset heading) {
    final base = tip - heading * _arrowLength;
    final normal = Offset(-heading.dy, heading.dx) * _arrowHalfWidth;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(base.dx + normal.dx, base.dy + normal.dy)
        ..lineTo(base.dx - normal.dx, base.dy - normal.dy)
        ..close(),
      _fill,
    );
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
  bool shouldRepaint(FlowchartEdgesPainter old) =>
      !listEquals(old.routes, routes);
}
