import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_tabs_view.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';

/// Estado, Tableros y Sesiones del proyecto abierto, como pestañas
/// compactas. Cada una lleva al centro lo suyo; la marcada es la que el
/// centro está mostrando.
///
/// Estado avisa en rojo, con cuántos chequeos fallan, cuando la carpeta de
/// tareas tiene problemas; en forma, dice cuánto avanzó.
class SidebarProjectTabs extends StatelessWidget {
  const SidebarProjectTabs({
    super.key,
    required this.view,
    required this.onStatus,
    required this.onBoards,
    required this.onSessions,
  });

  /// Las pestañas ya resueltas por el ViewModel.
  final SidebarTabsView view;

  final VoidCallback onStatus;
  final VoidCallback onBoards;
  final VoidCallback onSessions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(SidebarMetrics.tabsIndent, 4, 4, 4),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(SidebarMetrics.fieldRadius),
      ),
      child: Row(
        spacing: 2,
        children: [
          Expanded(
            child: _Tab(
              label: view.statusOk
                  ? t.sidebarTabStatusPercent(view.statusPercent)
                  : t.sidebarTabStatusProblems(view.statusProblems),
              tooltip: view.statusOk
                  ? ''
                  : t.sidebarTooltipStatusProblems(view.statusProblems),
              isWarning: !view.statusOk,
              isSelected: view.selected == .status,
              onTap: onStatus,
            ),
          ),
          Expanded(
            child: _Tab(
              label: t.sidebarTabBoards(view.boards),
              isSelected: view.selected == .boards,
              onTap: onBoards,
            ),
          ),
          Expanded(
            child: _Tab(
              label: t.sidebarTabSessions(view.sessions),
              isSelected: view.selected == .sessions,
              onTap: onSessions,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isWarning = false,
    this.tooltip = '',
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isWarning;

  /// Vacío: sin tooltip.
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(SidebarMetrics.tabRadius);
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: Material(
        color: isSelected ? scheme.surfaceContainerHigh : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          hoverColor: scheme.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              mainAxisAlignment: .center,
              children: [
                if (isWarning) ...[
                  Icon(
                    Icons.warning_amber_rounded,
                    size: SidebarMetrics.smallSize,
                    color: scheme.error,
                  ),
                  const SizedBox(width: 3),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: SidebarMetrics.smallSize,
                      color: isSelected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
