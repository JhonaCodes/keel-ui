import 'package:flutter/material.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/integrations/catalog_bundle/catalog_bundle.dart';
import 'package:keel_ui/src/modules/agent_profiles/ui/screen/agent_profile_form_screen.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';

/// Un agente en la lista: una línea con «rol · modelo · esfuerzo · skills ·
/// reglas · e2e»; abierto, su rol, modelo, skills y reglas.
class AgentProfileTile extends StatelessWidget {
  const AgentProfileTile({super.key, required this.profile});

  final AgentProfile profile;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.formTitleDeleteAgent,
      body: t.formConfirmDeleteAgent(profile.name),
      destructive: true,
    );
    if (confirmed) {
      AgentProfilesService.instance.notifier.deleteProfile(profile.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = AgentProfilesService.instance.notifier;
    final locked = viewmodel.isLocked(profile);
    return CatalogRow(
      listKey: AgentProfilesViewModel.listKey,
      id: profile.id,
      name: profile.name,
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              if (profile.role.isNotEmpty) profile.role,
              profile.toModelLabel(),
              profile.toEffortLabel(),
              t.catalogSkills(profile.skills.length),
              if (profile.rules.isNotEmpty)
                t.agentRuleCount(profile.rules.length),
            ].join(' · '),
          ),
          if (viewmodel.hasE2e(profile)) ...[
            const TextSpan(text: ' · '),
            const TextSpan(text: 'e2e', style: CatalogMetaStyle.accent),
          ],
        ],
      ),
      actions: [
        CatalogLockButton(
          kind: CatalogLockKind.agent,
          name: profile.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.tooltipEditAgent,
          onPressed: locked
              ? null
              : () => openAgentProfileFormScreen(context, initial: profile),
        ),
        CatalogIconAction(
          icon: Icons.inventory_2_outlined,
          tooltip: t.tooltipExportAsPackage,
          onPressed: () =>
              openBundleExportPanel(context, BundleKind.agent, profile.name),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.tooltipDeleteAgent,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _AgentProfileDetail(profile: profile),
    );
  }
}

class _AgentProfileDetail extends StatelessWidget {
  const _AgentProfileDetail({required this.profile});

  final AgentProfile profile;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogDetailGrid(
      entries: [
        if (profile.role.isNotEmpty)
          (t.agentRoleLabel, CatalogDetailText(profile.role)),
        (
          t.agentModelLabel,
          CatalogDetailText(
            t.agentModelEffort(profile.toModelLabel(), profile.toEffortLabel()),
          ),
        ),
        if (profile.skills.isNotEmpty)
          (t.catalogSkillsLabel, CatalogChips(names: profile.skills)),
        if (profile.rules.isNotEmpty)
          (t.catalogRulesLabel, CatalogChips(names: profile.rules)),
      ],
    );
  }
}

extension AgentProfileLabels on AgentProfile {
  String toModelLabel() => modelLabelFor(provider, model);

  String toEffortLabel() => effortLabel(effort);
}
