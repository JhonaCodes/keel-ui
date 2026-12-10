import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:file_selector/file_selector.dart';

Future<void> savePngBytes(
  Uint8List bytes, {
  required String suggestedName,
}) async {
  final location = await getSaveLocation(
    suggestedName: suggestedName,
    acceptedTypeGroups: const [
      XTypeGroup(label: 'PNG', extensions: ['png']),
    ],
  );
  if (location == null) return;

  await File(location.path).writeAsBytes(bytes);
}

/// El PNG de lo que dibuja la `RepaintBoundary` que lleva esta clave, a
/// [pixelRatio] (2: nítido en pantallas retina). Null si la clave no está
/// montada o no es de una `RepaintBoundary`.
extension RepaintBoundaryPng on GlobalKey {
  Future<Uint8List?> toPngBytes({double pixelRatio = 2}) async {
    final boundary = currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }
}
