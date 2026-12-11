import 'package:flutter/material.dart';

import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';

/// Proveedor, modelo y esfuerzo del chat en una ficha con tres submenús.
class ChatModelChip extends StatelessWidget {
  const ChatModelChip({
    super.key,
    required this.menu,
    required this.onProvider,
    required this.onModel,
    required this.onEffort,
    this.onEditDefaults,
  });

  /// Qué hay para elegir y qué está elegido, ya resuelto por
  /// [ChatThreadViewModel.modelMenuOf].
  final ChatModelMenu menu;
  final ValueChanged<AgentProvider> onProvider;
  final ValueChanged<String> onModel;
  final ValueChanged<String> onEffort;
  final VoidCallback? onEditDefaults;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = t.chatModelEffort(
      menu.modelLabel,
      menu.effortLabel.isEmpty ? t.keelAiDefaultsAutomatic : menu.effortLabel,
    );

    final iconsOnly = ComposerToolbarDensity.iconsOnlyOf(context);
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        SubmenuButton(
          menuChildren: [
            for (final option in menu.providers)
              _ChoiceItem(
                label: option.label,
                selected: option == menu.provider,
                onPressed: () => onProvider(option),
              ),
          ],
          child: Text(t.chatProvider),
        ),
        SubmenuButton(
          menuChildren: [
            for (final option in menu.models)
              _ChoiceItem(
                label: option.label,
                selected: option.alias == menu.model,
                onPressed: () => onModel(option.alias),
              ),
          ],
          child: Text(t.chatModel),
        ),
        SubmenuButton(
          menuChildren: [
            for (final level in menu.efforts)
              _ChoiceItem(
                label: level.label,
                selected: level.alias == menu.effort,
                onPressed: () => onEffort(level.alias),
              ),
          ],
          child: Text(t.chatEffort),
        ),
        if (onEditDefaults case final editDefaults?)
          MenuItemButton(
            leadingIcon: const Icon(Icons.settings_outlined, size: 16),
            onPressed: editDefaults,
            child: Text(t.keelAiDefaults),
          ),
      ],
      builder: (context, controller, _) => ChatComposerChip(
        label: iconsOnly ? null : label,
        icon: iconsOnly ? Icons.tune : null,
        outlined: true,
        tooltip: '${t.chatModelAndEffortTooltip} · $label',
        trailing: iconsOnly
            ? null
            : const Text(
                '▾',
                style: TextStyle(fontSize: 10, color: AppColors.inkSoft),
              ),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Una opción del menú, con un tilde si es la elegida.
class _ChoiceItem extends StatelessWidget {
  const _ChoiceItem({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return MenuItemButton(
      onPressed: onPressed,
      leadingIcon: Icon(
        Icons.check,
        size: 16,
        color: selected ? AppColors.brass : Colors.transparent,
      ),
      child: Text(label),
    );
  }
}
