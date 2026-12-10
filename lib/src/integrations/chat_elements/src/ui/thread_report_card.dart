import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El marco de un reporte del hilo: la tarjeta con su encabezado —ícono,
/// título en negrita, lo que acompaña al título y una nota a la derecha— y
/// el cuerpo del reporte debajo de una línea.
///
/// Es lo que comparten «Cambios de este paso», «Dónde impacta», la cobertura,
/// el uso y los bloques de reporte de un mensaje: que todos tengan la misma
/// cabeza es lo que hace que se lean como la misma familia.
class ThreadReportCard extends StatelessWidget {
  const ThreadReportCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.details = const [],
    this.note = '',
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;

  /// Lo que va pegado al título: «3 archivos +167 −1», «6 de 8 áreas…».
  final List<Widget> details;

  /// El texto tenue alineado a la derecha.
  final String note;

  /// Una acción al final del encabezado.
  final Widget? trailing;

  static const radius = 10.0;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: .antiAlias,
    decoration: ShapeDecoration(
      color: AppColors.panel,
      shape: radius.smoothBorder(side: const BorderSide(color: AppColors.rule)),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _ReportHeader(
          icon: icon,
          title: title,
          details: details,
          note: note,
          trailing: trailing,
        ),
        child,
      ],
    ),
  );
}

class _ReportHeader extends StatelessWidget {
  const _ReportHeader({
    required this.icon,
    required this.title,
    required this.details,
    required this.note,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final List<Widget> details;
  final String note;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.rule)),
    ),
    child: Row(
      spacing: 10,
      children: [
        Icon(icon, size: 13, color: AppColors.ink),
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: .w600,
            color: AppColors.ink,
          ),
        ),
        // Lo que acompaña al título se lleva tres partes del espacio libre y
        // la nota dos: el texto del encabezado pesa más que la aclaración de
        // la derecha. Sin nota, se lleva todo y la acción queda al borde.
        Expanded(flex: 3, child: Row(spacing: 10, children: details)),
        if (note.isNotEmpty)
          Expanded(
            flex: 2,
            child: Text(
              note,
              maxLines: 1,
              overflow: .ellipsis,
              textAlign: .right,
              style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
          ),
        ?trailing,
      ],
    ),
  );
}

/// Un texto del encabezado en tono suave, que se corta si no entra.
class ReportHeaderText extends StatelessWidget {
  const ReportHeaderText(
    this.text, {
    super.key,
    this.color = AppColors.inkSoft,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Flexible(
    child: Text(
      text,
      overflow: .ellipsis,
      maxLines: 1,
      style: TextStyle(fontSize: 12, color: color),
    ),
  );
}
