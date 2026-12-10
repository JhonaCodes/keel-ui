import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/assistant/model/assistant_window_state.dart';

/// The Keel AI conversation history: pick one to open it, or delete it with
/// the trash icon on its row. Shared by the dock and the separate window so
/// both lists behave the same.
class ConversationHistoryMenu extends StatelessWidget {
  const ConversationHistoryMenu({
    super.key,
    required this.conversations,
    required this.selectedId,
    required this.onSelect,
    required this.onDelete,
    this.iconSize,
    this.iconColor,
  });

  final List<AssistantSessionSummary> conversations;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// Runs only after the user confirmed.
  final ValueChanged<String> onDelete;

  final double? iconSize;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: AppLocalizations.of(context).dockConversations,
      icon: Icon(Icons.history, size: iconSize),
      iconColor: iconColor,
      onSelected: onSelect,
      itemBuilder: (_) => [
        ...conversations.map(
          (entry) => PopupMenuItem<String>(
            value: entry.id,
            padding: const EdgeInsets.only(left: 8, right: 4),
            child: _ConversationRow(
              entry: entry,
              selected: entry.id == selectedId,
              onDelete: () => _confirmAndDelete(context, entry),
            ),
          ),
        ),
      ],
    );
  }

  /// [context] is the button's, not the menu's: the menu closes before the
  /// confirmation opens, and its context goes with it.
  Future<void> _confirmAndDelete(
    BuildContext context,
    AssistantSessionSummary entry,
  ) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.conversationDelete,
      body: t.conversationDeleteConfirmation(entry.label),
      confirmLabel: t.conversationDelete,
      destructive: true,
    );
    if (confirmed) onDelete(entry.id);
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.entry,
    required this.selected,
    required this.onDelete,
  });

  final AssistantSessionSummary entry;
  final bool selected;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        SizedBox.square(
          dimension: 20,
          child: selected
              ? const Icon(Icons.check, size: 18, color: AppColors.inkSoft)
              : null,
        ),
        Expanded(child: Text(entry.label)),
        IconButton(
          tooltip: AppLocalizations.of(context).conversationDelete,
          visualDensity: .compact,
          iconSize: 16,
          color: AppColors.inkSoft,
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            // Close the menu first: the confirmation opens over the app,
            // not over a menu that would stay open behind it.
            Navigator.of(context).pop();
            onDelete();
          },
        ),
      ],
    );
  }
}
