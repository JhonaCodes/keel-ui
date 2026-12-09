import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// La columna de lectura de un hilo a pantalla completa: 760 de ancho
/// máximo con 28 de margen a cada lado, centrada. El texto no se estira de
/// borde a borde de la ventana; se lee como una página.
abstract final class ChatColumn {
  static const double maxWidth = 760;
  static const double sidePadding = 28;

  /// El margen lateral de una lista que ocupa toda la ventana pero muestra
  /// su contenido en la columna. Va en el padding de la lista y no en un
  /// `Center`: así la rueda del mouse desplaza el hilo desde cualquier
  /// punto, no solo sobre el texto.
  static double sideInset(double availableWidth) =>
      math.max(sidePadding, (availableWidth - maxWidth) / 2 + sidePadding);
}

/// Pone [child] en la columna de lectura: centrado, con el margen lateral y
/// el ancho máximo del texto del hilo.
class ChatColumnBox extends StatelessWidget {
  const ChatColumnBox({super.key, required this.child, this.inner = true});

  final Widget child;

  /// Con margen adentro (el ancho del texto, 704) o sin él (el ancho de la
  /// píldora del compositor, 760).
  final bool inner;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ChatColumn.sidePadding),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: inner
                ? ChatColumn.maxWidth - 2 * ChatColumn.sidePadding
                : ChatColumn.maxWidth,
          ),
          child: child,
        ),
      ),
    );
  }
}
