import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_section_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_section_viewmodel.dart';

/// El menú de la sección Keel, a la izquierda, como el de Ajustes: los
/// grupos separados por una línea, la parte abierta resaltada y, al lado de
/// cada una, lo que avisa — las aprobaciones esperando en latón.
class KeelSectionMenu extends StatelessWidget {
  const KeelSectionMenu({
    super.key,
    required this.state,
    required this.onSelect,
  });

  final KeelSectionState state;
  final ValueChanged<KeelSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      width: 200,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.rule)),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        children: [
          ...KeelSectionViewModel.menuGroups.indexed.expand(
            (group) => [
              if (group.$1 > 0) const _KeelMenuRule(),
              ...group.$2.map(
                (section) => _KeelMenuItem(
                  label: section.toLabel(t),
                  badge: state.badgeFor(section, t),
                  isAlert: state.isAlert(section),
                  isSelected: state.section == section,
                  onTap: () => onSelect(section),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeelMenuRule extends StatelessWidget {
  const _KeelMenuRule();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    child: Divider(height: 1),
  );
}

class _KeelMenuItem extends StatelessWidget {
  const _KeelMenuItem({
    required this.label,
    required this.isSelected,
    required this.isAlert,
    required this.onTap,
    this.badge,
  });

  final String label;
  final bool isSelected;
  final bool isAlert;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Material(
      color: isSelected ? AppColors.raise : AppColors.bg,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            spacing: 6,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isSelected ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
              ),
              if (badge case final badge?)
                _KeelMenuBadge(label: badge, isAlert: isAlert),
            ],
          ),
        ),
      ),
    ),
  );
}

/// El número en latón de lo que espera, o el dato en gris de lo demás.
class _KeelMenuBadge extends StatelessWidget {
  const _KeelMenuBadge({required this.label, required this.isAlert});

  final String label;
  final bool isAlert;

  @override
  Widget build(BuildContext context) => switch (isAlert) {
    true => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.brass,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: .w700,
          color: AppColors.onBrass,
        ),
      ),
    ),
    false => Text(
      label,
      style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
    ),
  };
}
