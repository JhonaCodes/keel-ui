import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/keel_mark.dart';

/// El avatar de quien habla en un turno del hilo: un círculo de 20 en el
/// color del miembro con su inicial. Keel AI lleva la marca de Keel.
///
/// Es redondo y chico a propósito: encabeza una línea de texto («nombre ·
/// paso · hora»), no una tarjeta.
class TurnAuthorAvatar extends StatelessWidget {
  const TurnAuthorAvatar({
    super.key,
    required this.color,
    required this.name,
    this.isKeelAi = false,
    this.size = 20,
  });

  final Color color;
  final String name;
  final bool isKeelAi;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (isKeelAi) return KeelMark(size: size);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        name.initial,
        style: TextStyle(
          fontSize: size * 0.525,
          height: 1,
          fontWeight: FontWeight.w700,
          color: AppColors.void_,
        ),
      ),
    );
  }
}

/// Formato: la inicial de un nombre, en mayúscula. Un nombre vacío no tiene
/// letra.
extension _NameInitial on String {
  String get initial =>
      isEmpty ? '' : String.fromCharCode(runes.first).toUpperCase();
}
