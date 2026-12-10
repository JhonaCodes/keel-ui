import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/thread_timeline_presentation.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Hilo · Cambios · Herramientas · Uso · Mapa · E2E: la abierta sobre el
/// fondo elevado, las otras en tinta suave. Las cuentas salen de la línea
/// de tiempo de la sesión.
class SessionThreadTabs extends StatelessWidget {
  const SessionThreadTabs({
    super.key,
    required this.tab,
    required this.view,
    required this.onSelected,
    this.e2eStatus,
  });

  final SessionThreadTab tab;

  /// Null sin sesión abierta: las pestañas van sin cuentas.
  final SessionTimelineView? view;
  final ValueChanged<SessionThreadTab> onSelected;

  /// El punto de estado del motor de keel-e2e, junto a su pestaña.
  final Widget? e2eStatus;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Row(
        spacing: 4,
        children: [
          ...SessionThreadTab.values.map(
            (value) => _TabItem(
              label: value.toLabel(t, view),
              selected: value == tab,
              status: value == SessionThreadTab.e2e ? e2eStatus : null,
              onTap: () => onSelected(value),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.status,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    final shape = AppRadius.control.smoothBorder();
    return Material(
      color: selected ? AppColors.raise : Colors.transparent,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        hoverColor: AppColors.raise,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: .min,
            spacing: 5,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? AppColors.ink : AppColors.inkSoft,
                ),
              ),
              ?status,
            ],
          ),
        ),
      ),
    );
  }
}
