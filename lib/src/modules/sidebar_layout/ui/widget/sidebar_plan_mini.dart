import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';

/// El avance del plan de una sesión: una barra de 24 puntos y «hechos/total».
/// Verde cuando está todo hecho; dorada mientras falta.
///
/// Sin [showsBar] queda solo «3/9»: con el plan desplegado, la barra ancha
/// de abajo ya dice el avance.
class SidebarPlanMini extends StatelessWidget {
  const SidebarPlanMini({
    super.key,
    required this.done,
    required this.total,
    required this.ratio,
    required this.isComplete,
    this.showsBar = true,
  });

  final int done;
  final int total;

  /// Qué parte está cumplida, de 0 a 1.
  final double ratio;
  final bool isComplete;
  final bool showsBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      mainAxisSize: .min,
      children: [
        if (showsBar) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(SidebarMetrics.miniRadius),
            child: SizedBox(
              width: SidebarMetrics.miniWidth,
              height: SidebarMetrics.miniHeight,
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: SidebarMetrics.miniHeight,
                backgroundColor: scheme.outlineVariant,
                color: isComplete ? scheme.tertiary : scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 5),
        ],
        Text(
          AppLocalizations.of(context).sidebarPlanProgress(done, total),
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: SidebarMetrics.tinySize,
            color: scheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
