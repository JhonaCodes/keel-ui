import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/tools/model/tool.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/tools/ui/screen/tool_form_screen.dart';
import 'package:keel_ui/src/modules/tools/viewmodel/tools_viewmodel.dart';

/// Una tool en la lista: una línea con «runtime · primera frase»; abierta,
/// su descripción, el código, los secrets y quién la usa.
class ToolTile extends StatelessWidget {
  const ToolTile({super.key, required this.tool});

  final Tool tool;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.toolDeleteTitle,
      body: t.toolDeleteBody(tool.name),
      destructive: true,
    );
    if (confirmed) ToolsService.instance.notifier.deleteTool(tool.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = ToolsService.instance.notifier;
    final locked = viewmodel.isLocked(tool);
    final summary = viewmodel.summaryOf(tool);
    return CatalogRow(
      listKey: ToolsViewModel.listKey,
      id: tool.id,
      name: tool.name,
      meta: TextSpan(
        text: [tool.runtime.label, if (summary.isNotEmpty) summary].join(' · '),
      ),
      actions: [
        CatalogLockButton(
          kind: CatalogLockKind.tool,
          name: tool.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openToolFormScreen(context, initial: tool),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _ToolDetail(
        tool: tool,
        agents: viewmodel.agentsUsing(tool),
        hooks: viewmodel.hooksUsing(tool),
      ),
    );
  }
}

class _ToolDetail extends StatelessWidget {
  const _ToolDetail({
    required this.tool,
    required this.agents,
    required this.hooks,
  });

  final Tool tool;
  final List<String> agents;
  final List<String> hooks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (tool.description.isNotEmpty) CatalogDescription(tool.description),
        CatalogDetailGrid(
          entries: [
            (t.toolRuntimeLabel, CatalogDetailText(tool.runtime.label)),
            (t.toolCodeLabel, CatalogCodeBlock(tool.code, maxLines: 12)),
            if (tool.secretNames.isNotEmpty)
              (t.toolSecretsLabel, CatalogChips(names: tool.secretNames)),
            if (agents.isNotEmpty)
              (t.toolUsedByLabel, CatalogChips(names: agents)),
            if (hooks.isNotEmpty)
              (t.toolInHooksLabel, CatalogChips(names: hooks)),
          ],
        ),
      ],
    );
  }
}
