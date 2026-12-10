import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/settings/model/settings_navigation_state.dart';
import 'package:keel_ui/src/modules/settings/model/settings_section.dart';
import 'package:keel_ui/src/modules/settings/ui/settings_presentation.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_navigation_viewmodel.dart';

/// El menú de secciones de Ajustes, a la izquierda: los grupos separados por
/// una línea, la sección abierta resaltada y, al lado de cada una, lo que
/// necesita atención («sin worker», cuántos bloqueados).
class SettingsSectionMenu extends StatelessWidget {
  const SettingsSectionMenu({
    super.key,
    required this.state,
    required this.onSelect,
  });

  final SettingsNavigationState state;
  final ValueChanged<SettingsSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      width: 190,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.rule)),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        children: [
          ...SettingsNavigationViewModel.menuGroups.indexed.expand(
            (group) => [
              if (group.$1 > 0) const _SettingsMenuRule(),
              ...group.$2.map(
                (section) => _SettingsMenuItem(
                  label: section.toLabel(t),
                  badge: state.badgeFor(section, t),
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

class _SettingsMenuRule extends StatelessWidget {
  const _SettingsMenuRule();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    child: Divider(height: 1),
  );
}

class _SettingsMenuItem extends StatelessWidget {
  const _SettingsMenuItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badge,
  });

  final String label;
  final bool isSelected;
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
                Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkFaint,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
