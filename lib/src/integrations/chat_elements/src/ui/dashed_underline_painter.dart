import 'package:flutter/rendering.dart';

/// Una línea punteada contra el borde de abajo: lo que marca un `código`
/// que se puede abrir.
class DashedUnderlinePainter extends CustomPainter {
  const DashedUnderlinePainter({required this.color});

  final Color color;

  /// El trazo y el hueco, como fracción del alto de la línea de texto.
  static const _dashShare = 0.2;
  static const _gapShare = 0.14;

  static final Paint _stroke = Paint()..strokeWidth = 1;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = size.height * _dashShare;
    final step = dash + size.height * _gapShare;
    final y = size.height - _stroke.strokeWidth / 2;
    _stroke.color = color;
    for (var x = 0.0; x < size.width; x += step) {
      final end = x + dash < size.width ? x + dash : size.width;
      canvas.drawLine(Offset(x, y), Offset(end, y), _stroke);
    }
  }

  @override
  bool shouldRepaint(DashedUnderlinePainter oldDelegate) =>
      oldDelegate.color != color;
}
