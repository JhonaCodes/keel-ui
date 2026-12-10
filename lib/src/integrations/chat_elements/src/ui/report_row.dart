import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Una fila de una tarjeta de reporte: una marca opcional (✓ ✗ ○), el título
/// en negrita y debajo sus campos «etiqueta · valor». Es la forma de toda
/// tabla de un mensaje y de los contrafactuales: una tarjeta por fila en vez
/// de columnas que se salen por la derecha.
class ReportRow extends StatelessWidget {
  const ReportRow({
    super.key,
    required this.title,
    required this.fields,
    this.isFirst = false,
    this.marker,
  });

  final String title;
  final List<Widget> fields;

  /// La primera fila no lleva la línea de arriba: ya está la del
  /// encabezado de la tarjeta.
  final bool isFirst;
  final Widget? marker;

  static const markerWidth = 22.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: isFirst
          ? null
          : const Border(top: BorderSide(color: AppColors.raise)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 8,
        children: [
          if (marker case final mark?)
            SizedBox(width: markerWidth - 8, child: mark),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: .w600,
                    color: AppColors.ink,
                  ),
                ),
                ...fields,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Un campo de una [ReportRow]: la etiqueta tenue a la izquierda y el valor
/// a su lado, que puede ser texto o fichas.
class ReportRowField extends StatelessWidget {
  const ReportRowField({super.key, required this.label, required this.value});

  final String label;
  final Widget value;

  static const labelWidth = 80.0;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 8,
    children: [
      if (label.isNotEmpty)
        SizedBox(
          width: labelWidth,
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                height: 1.5,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ),
      Expanded(child: value),
    ],
  );
}

/// El texto de un campo de fila.
class ReportRowValue extends StatelessWidget {
  const ReportRowValue(this.text, {super.key, this.color = AppColors.ink});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 12, height: 1.5, color: color));
}

/// Una lista de nombres —tests que rompen, entradas de una celda— como
/// fichas que se acomodan en varias líneas. Son etiquetas, no botones:
/// van con forma de pastilla.
class NameChips extends StatelessWidget {
  const NameChips({super.key, required this.names, this.isFailure = false});

  final List<String> names;

  /// Rojas para tests que fallan; neutras para cualquier otra lista.
  final bool isFailure;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      ...names.map((name) => _NameChip(name: name, isFailure: isFailure)),
    ],
  );
}

class _NameChip extends StatelessWidget {
  const _NameChip({required this.name, required this.isFailure});

  final String name;
  final bool isFailure;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7),
    decoration: ShapeDecoration(
      shape: AppRadius.pill.smoothBorder(
        side: BorderSide(
          color: isFailure
              ? AppColors.removed.withValues(alpha: 0.5)
              : AppColors.rule,
        ),
      ),
    ),
    child: Text(
      name,
      style: TextStyle(
        fontSize: 11,
        height: 1.5,
        color: isFailure ? AppColors.errInk : AppColors.inkSoft,
      ),
    ),
  );
}

/// Una pastilla de estado: «limpio», «pasa», «sin hacer».
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.borderColor,
  });

  final String label;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: ShapeDecoration(
      shape: AppRadius.pill.smoothBorder(side: BorderSide(color: borderColor)),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: TextStyle(fontSize: 10.5, height: 1.4, color: color),
    ),
  );
}

/// Un comando como ficha: fondo hundido, borde y letra de latón.
class CommandChip extends StatelessWidget {
  const CommandChip({super.key, required this.command});

  final String command;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 3),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
    decoration: ShapeDecoration(
      color: AppColors.void_,
      shape: 6.smoothBorder(side: const BorderSide(color: AppColors.rule)),
    ),
    child: Text(
      command,
      style: const TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: 11.5,
        height: 1.4,
        color: AppColors.brass,
      ),
    ),
  );
}
