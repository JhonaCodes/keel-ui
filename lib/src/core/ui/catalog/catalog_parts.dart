import 'package:flutter/material.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Los colores de una pastilla o un punto de estado.
enum CatalogTone { neutral, brass, green, red, faint }

extension CatalogToneColor on CatalogTone {
  Color get color => switch (this) {
    CatalogTone.neutral => AppColors.inkSoft,
    CatalogTone.brass => AppColors.brass,
    CatalogTone.green => AppColors.added,
    CatalogTone.red => AppColors.removed,
    CatalogTone.faint => AppColors.inkFaint,
  };
}

/// Una acción de ícono de la fila (candado, editar, exportar, eliminar).
/// Con [danger], el ícono se pone rojo al pasar el mouse.
class CatalogIconAction extends StatelessWidget {
  const CatalogIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.danger = false,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool danger;

  /// Resaltado en latón (un candado puesto).
  final bool active;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    iconSize: 16,
    visualDensity: VisualDensity.compact,
    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
    padding: EdgeInsets.zero,
    color: active ? AppColors.brass : AppColors.inkSoft,
    hoverColor: danger ? AppColors.removed.withValues(alpha: 0.15) : null,
    icon: Icon(icon),
  );
}

/// Una acción de texto de la fila («Probar», «Instalar», «Cargar valor»).
class CatalogTextAction extends StatelessWidget {
  const CatalogTextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final shape = AppRadius.control.smoothBorder();
    const padding = EdgeInsets.symmetric(horizontal: 10);
    const size = Size(0, 26);
    const text = TextStyle(fontSize: 11.5, fontWeight: .w600);
    return switch (primary) {
      true => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brass,
          foregroundColor: AppColors.onBrass,
          shape: shape,
          padding: padding,
          minimumSize: size,
          textStyle: text,
        ),
        child: Text(label),
      ),
      false => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.userBubbleBorder),
          shape: shape,
          padding: padding,
          minimumSize: size,
          textStyle: text,
        ),
        child: Text(label),
      ),
    };
  }
}

/// Una pastilla después del nombre: «global», «pendiente», «abierto».
class CatalogPill extends StatelessWidget {
  const CatalogPill({
    super.key,
    required this.label,
    this.tone = CatalogTone.neutral,
  });

  final String label;
  final CatalogTone tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
    decoration: BoxDecoration(
      border: Border.all(
        color: tone == CatalogTone.neutral ? AppColors.rule : tone.color,
      ),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 10.5, fontWeight: .w500, color: tone.color),
    ),
  );
}

/// Un punto de estado antes del nombre: verde responde, rojo falla, gris
/// pausado.
class CatalogStatusDot extends StatelessWidget {
  const CatalogStatusDot({super.key, required this.tone});

  final CatalogTone tone;

  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(color: tone.color, shape: BoxShape.circle),
  );
}

/// El título de un grupo dentro de la lista: «Instaladas», «Workflows · 4».
class CatalogGroupHeader extends StatelessWidget {
  const CatalogGroupHeader({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    ),
  );
}

/// El detalle de una fila abierta: etiqueta a la izquierda, valor a la
/// derecha.
class CatalogDetailGrid extends StatelessWidget {
  const CatalogDetailGrid({super.key, required this.entries});

  final List<(String, Widget)> entries;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 8,
    children: [
      ...entries.map(
        (entry) => Row(
          crossAxisAlignment: .start,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                entry.$1,
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
              ),
            ),
            Expanded(child: entry.$2),
          ],
        ),
      ),
    ],
  );
}

/// Un valor de texto del detalle.
class CatalogDetailText extends StatelessWidget {
  const CatalogDetailText(this.text, {super.key, this.soft = false});

  final String text;
  final bool soft;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      height: 1.5,
      color: soft ? AppColors.inkSoft : AppColors.ink,
    ),
  );
}

/// La descripción larga de una fila abierta, con un ancho de lectura.
class CatalogDescription extends StatelessWidget {
  const CatalogDescription(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          height: 1.6,
          color: AppColors.ink,
        ),
      ),
    ),
  );
}

/// Nombres como fichas chicas; pasados [max], las primeras y «+N».
class CatalogChips extends StatelessWidget {
  const CatalogChips({super.key, required this.names, this.max = 8});

  final List<String> names;
  final int max;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      ...names.take(max).map((name) => _CatalogChip(label: name)),
      if (names.length > max)
        _CatalogChip(label: '+${names.length - max}', accent: true),
    ],
  );
}

class _CatalogChip extends StatelessWidget {
  const _CatalogChip({required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.rule),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11,
        color: accent ? AppColors.brass : AppColors.inkSoft,
      ),
    ),
  );
}

/// Un comando o contenido en bloque de código dentro del detalle.
class CatalogCodeBlock extends StatelessWidget {
  const CatalogCodeBlock(this.code, {super.key, this.maxLines});

  final String code;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.void_,
      border: Border.all(color: AppColors.rule),
      borderRadius: BorderRadius.circular(6),
    ),
    child: SelectableText(
      code,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.ink),
    ),
  );
}

/// Lista vacía o búsqueda sin resultados: qué pasó y qué hacer.
class CatalogEmpty extends StatelessWidget {
  const CatalogEmpty({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
    child: Column(
      spacing: 6,
      children: [
        Text(
          title,
          textAlign: .center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: .w600,
            color: AppColors.ink,
          ),
        ),
        Text(
          body,
          textAlign: .center,
          style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
        ),
      ],
    ),
  );
}

/// La lista con el relleno de las listas de catálogo.
class CatalogListBody extends StatelessWidget {
  const CatalogListBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
    children: children,
  );
}

/// Los estilos de la línea de datos: resaltado latón, error y verde.
mixin CatalogMetaStyle {
  static const accent = TextStyle(color: AppColors.brass);
  static const error = TextStyle(color: AppColors.errInk);
  static const ok = TextStyle(color: AppColors.added);
  static const soft = TextStyle(color: AppColors.inkSoft);
}
