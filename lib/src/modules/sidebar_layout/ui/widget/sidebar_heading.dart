import 'package:flutter/material.dart';

import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';

/// El título de una sección de la lista («En curso · 3», «Grupos»): chico,
/// en caso oración y apagado. Con [expanded] lleva el galón y un clic la
/// pliega.
class SidebarHeading extends StatelessWidget {
  const SidebarHeading({
    super.key,
    required this.label,
    this.expanded,
    this.onToggle,
  });

  final String label;

  /// Null en un título que no pliega nada.
  final bool? expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: SidebarMetrics.sectionSize,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: Row(
          children: [
            if (expanded case final open?) ...[
              SidebarChevron(expanded: open),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(label, overflow: .ellipsis, style: style),
            ),
          ],
        ),
      ),
    );
  }
}

/// El galón de texto del mockup: «▾» abierto, «›» plegado.
class SidebarChevron extends StatelessWidget {
  const SidebarChevron({super.key, required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: SidebarMetrics.glyphSize,
      child: Text(
        expanded ? SidebarGlyphs.chevronOpen : SidebarGlyphs.chevronClosed,
        textAlign: .center,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: SidebarMetrics.glyphSize,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
