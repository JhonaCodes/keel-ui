import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/skills/model/skill.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/integrations/catalog_bundle/catalog_bundle.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/skills/ui/screen/skill_form_screen.dart';
import 'package:keel_ui/src/modules/skills/viewmodel/skills_viewmodel.dart';

/// Una skill en la lista: una línea con «primera frase · agentes ·
/// workflows» (o «sin uso») y la pastilla «global»; abierta, su descripción
/// y quién la usa.
class SkillTile extends StatelessWidget {
  const SkillTile({super.key, required this.skill});

  final Skill skill;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.skillDeleteTitle,
      body: t.skillDeleteBody(skill.name),
      destructive: true,
    );
    if (confirmed) SkillsService.instance.notifier.deleteSkill(skill.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = SkillsService.instance.notifier;
    final locked = viewmodel.isLocked(skill);
    final agents = viewmodel.agentsUsing(skill);
    final workflows = viewmodel.workflowsUsing(skill);
    final summary = viewmodel.summaryOf(skill);
    return CatalogRow(
      listKey: SkillsViewModel.listKey,
      id: skill.id,
      name: skill.name,
      tag: skill.isGlobal ? const _GlobalPill() : null,
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              if (summary.isNotEmpty) summary,
              if (agents.isNotEmpty) t.skillAgentCount(agents.length),
              if (workflows.isNotEmpty) t.skillWorkflowCount(workflows.length),
            ].join(' · '),
          ),
          if (viewmodel.isUnused(skill)) ...[
            const TextSpan(text: ' · '),
            TextSpan(text: t.skillUnused, style: CatalogMetaStyle.error),
          ],
        ],
      ),
      actions: [
        CatalogLockButton(
          kind: CatalogLockKind.skill,
          name: skill.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openSkillFormScreen(context, initial: skill),
        ),
        CatalogIconAction(
          icon: Icons.inventory_2_outlined,
          tooltip: t.tooltipExportAsPackage,
          onPressed: () =>
              openBundleExportPanel(context, BundleKind.skill, skill.name),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _SkillDetail(
        description: viewmodel.descriptionOf(skill),
        agents: agents,
        workflows: workflows,
      ),
    );
  }
}

class _GlobalPill extends StatelessWidget {
  const _GlobalPill();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Tooltip(
      message: t.skillGlobalTooltip,
      child: CatalogPill(label: t.labelGlobal),
    );
  }
}

class _SkillDetail extends StatelessWidget {
  const _SkillDetail({
    required this.description,
    required this.agents,
    required this.workflows,
  });

  final String description;
  final List<String> agents;
  final List<String> workflows;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (description.isNotEmpty) CatalogDescription(description),
        CatalogDetailGrid(
          entries: [
            if (agents.isNotEmpty)
              (t.skillUsedByLabel, CatalogChips(names: agents, max: 4)),
            if (workflows.isNotEmpty)
              (t.skillInWorkflowsLabel, CatalogChips(names: workflows)),
          ],
        ),
      ],
    );
  }
}
