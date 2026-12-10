import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/file_diff.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// El minimapa de la fila de un archivo: la barra es el archivo entero y cada
/// marca, dónde cayó un cambio. Una marca angosta (un par de líneas) se
/// dibuja con su color pleno; una que cubre buena parte del archivo —un
/// archivo nuevo, entero sumado— va a media luz para no gritar.
class DiffMinimapPainter extends CustomPainter {
  const DiffMinimapPainter({required this.marks});

  final List<DiffMark> marks;

  static final _track = Paint()..color = AppColors.raise;
  static final _mark = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final markWidth = size.width * 0.034;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.height * 0.25),
      ),
      _track,
    );
    for (final mark in marks) {
      final width = math.max(markWidth, (mark.end - mark.start) * size.width);
      final left = math.min(mark.start * size.width, size.width - width);
      final color = mark.kind.markColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 0, width, size.height),
          Radius.circular(size.height * 0.125),
        ),
        _mark
          ..color = width > markWidth * 2
              ? color.withValues(alpha: 0.5)
              : color,
      );
    }
  }

  @override
  bool shouldRepaint(DiffMinimapPainter old) => !listEquals(old.marks, marks);
}
