import 'package:flutter/material.dart';
import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';

import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/agents/service/chat_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_model_chip.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/model_catalog_viewmodel.dart';

/// Provider, model and effort for the active conversation.
class ChatModelPicker extends StatefulWidget {
  const ChatModelPicker({
    super.key,
    required this.agent,
    required this.actions,
    this.catalog,
    this.onEditDefaults,
  });

  final Agent agent;
  final ChatActions actions;
  final RemoteModelCatalog? catalog;
  final VoidCallback? onEditDefaults;

  @override
  State<ChatModelPicker> createState() => _ChatModelPickerState();
}

class _ChatModelPickerState extends State<ChatModelPicker> {
  late Future<List<AgentModelOption>> _models = _load();

  Future<List<AgentModelOption>> _load() =>
      widget.catalog?.load(widget.agent.provider) ??
      ModelCatalogService.instance.notifier.load(widget.agent.provider);

  @override
  void didUpdateWidget(covariant ChatModelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agent.provider != widget.agent.provider ||
        oldWidget.catalog != widget.catalog) {
      _models = _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final actions = widget.actions;
    final providers =
        widget.catalog?.providers(keep: agent.provider) ??
        ModelCatalogService.instance.notifier.providers(keep: agent.provider);
    return FutureBuilder<List<AgentModelOption>>(
      // Discard the previous provider's models while the new catalog loads.
      key: ValueKey((agent.provider, widget.catalog)),
      future: _models,
      builder: (context, snapshot) => ChatModelChip(
        menu: ChatThreadService.instance.notifier.modelMenuOf(
          agent: agent,
          loaded: snapshot.data,
          providers: providers,
        ),
        onEditDefaults: widget.onEditDefaults,
        onProvider: (provider) => actions.setAgentProvider(agent.id, provider),
        onModel: (model) => actions.setAgentModel(agent.id, model),
        onEffort: (effort) => actions.setAgentEffort(agent.id, effort),
      ),
    );
  }
}

/// Full read and write access to the disk for this chat. Turning it on asks
/// first; turning it off doesn't.
class FileSystemAccessButton extends StatelessWidget {
  const FileSystemAccessButton({
    super.key,
    required this.agent,
    required this.actions,
    this.dense = false,
  });

  final Agent agent;
  final ChatActions actions;

  /// 28 × 28 with a 16 px icon, like the other actions of a dock header.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final enabled = agent.fullFileSystemAccess;
    return IconButton(
      tooltip: enabled
          ? t.filesystemAccessEnabledTooltip
          : t.filesystemAccessGrantTooltip,
      icon: Icon(
        enabled ? Icons.folder_open : Icons.folder_off_outlined,
        size: dense ? 16 : 18,
        color: enabled ? Theme.of(context).colorScheme.error : null,
      ),
      color: dense ? AppColors.inkSoft : null,
      constraints: dense
          ? const BoxConstraints.tightFor(width: 28, height: 28)
          : null,
      padding: dense ? EdgeInsets.zero : null,
      onPressed: () => _toggle(context),
    );
  }

  Future<void> _toggle(BuildContext context) async {
    if (agent.fullFileSystemAccess) {
      actions.setAgentFullFileSystemAccess(agent.id, false);
      return;
    }
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.filesystemAccessTitle,
      body: t.filesystemAccessBody(agent.name),
      confirmLabel: t.filesystemAccessGrant,
    );
    if (confirmed) actions.setAgentFullFileSystemAccess(agent.id, true);
  }
}
