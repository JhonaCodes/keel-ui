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
        spacing: 6,
        children: [
          ...SessionThreadTab.values.map(
            (value) => _TabItem(
              icon: value.icon,
              label: value.toTitle(t),
              count: value.toCount(view),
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

/// Una pestaña con forma de botón: ícono, nombre y su cuenta en ficha. La
/// abierta va rellena y con borde latón; las otras con borde fino, así cada
/// una se lee como algo que se toca y no como una línea de texto.
class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.status,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    final shape = AppRadius.control.smoothBorder(
      side: BorderSide(
        color: selected
            ? AppColors.brass.withValues(alpha: 0.55)
            : AppColors.rule,
      ),
    );
    final ink = selected ? AppColors.ink : AppColors.inkSoft;
    return Material(
      color: selected ? AppColors.raise : Colors.transparent,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        hoverColor: AppColors.raise,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: .min,
            spacing: 7,
            children: [
              Icon(icon, size: 14, color: selected ? AppColors.brass : ink),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  color: ink,
                  fontWeight: selected ? .w600 : .w400,
                ),
              ),
              if (count > 0) _TabCount(count: count, selected: selected),
              ?status,
            ],
          ),
        ),
      ),
    );
  }
}

/// La cuenta de una pestaña como ficha: es un estado, no un botón.
class _TabCount extends StatelessWidget {
  const _TabCount({required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: ShapeDecoration(
      color: selected
          ? AppColors.brass.withValues(alpha: 0.18)
          : AppColors.raise,
      shape: const StadiumBorder(),
    ),
    child: Text(
      '$count',
      style: TextStyle(
        fontSize: 10.5,
        color: selected ? AppColors.brass : AppColors.inkSoft,
        fontWeight: .w600,
      ),
    ),
  );
}
