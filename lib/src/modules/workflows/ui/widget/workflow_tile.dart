import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/integrations/catalog_bundle/catalog_bundle.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/workflows/service/workflow_deletion_service.dart';
import 'package:keel_ui/src/modules/workflows/ui/screen/workflow_form_screen.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';

/// Un workflow en la lista: una línea con «tipo · responsable · pasos ·
/// skills · e2e»; abierto, su descripción, pasos, skills y compuertas.
class WorkflowTile extends StatelessWidget {
  const WorkflowTile({super.key, required this.workflow});

  final Workflow workflow;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.workflowDeleteTitle,
      body: t.workflowDeleteBody(workflow.name),
      destructive: true,
    );
    if (confirmed) workflowDeletionService.deleteWorkflow(workflow.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = WorkflowsService.instance.notifier;
    final locked = viewmodel.isLocked(workflow);
    final skills = viewmodel.skillsOf(workflow);
    return CatalogRow(
      listKey: WorkflowsViewModel.listKey,
      id: workflow.id,
      name: workflow.name,
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              workflow.kind.toLabel(t),
              workflow.policy.resolutionRole.isEmpty
                  ? t.workflowAnyMember
                  : workflow.policy.resolutionRole,
              t.catalogSteps(workflow.capabilities.length),
              t.catalogSkills(skills.length),
            ].join(' · '),
          ),
          if (viewmodel.hasE2e(workflow)) ...[
            const TextSpan(text: ' · '),
            const TextSpan(text: 'e2e', style: CatalogMetaStyle.accent),
          ],
        ],
      ),
      actions: [
        CatalogLockButton(
          kind: CatalogLockKind.workflow,
          name: workflow.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openWorkflowFormScreen(context, initial: workflow),
        ),
        CatalogIconAction(
          icon: Icons.inventory_2_outlined,
          tooltip: t.tooltipExportAsPackage,
          onPressed: () => openBundleExportPanel(
            context,
            BundleKind.workflow,
            workflow.name,
          ),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _WorkflowDetail(workflow: workflow, skills: skills),
    );
  }
}

class _WorkflowDetail extends StatelessWidget {
  const _WorkflowDetail({required this.workflow, required this.skills});

  final Workflow workflow;
  final List<String> skills;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (workflow.whenToApply.isNotEmpty)
          CatalogDescription(workflow.whenToApply),
        CatalogDetailGrid(
          entries: [
            (
              t.catalogResponsible,
              CatalogDetailText(
                workflow.policy.resolutionRole.isEmpty
                    ? t.workflowAnyMember
                    : workflow.policy.resolutionRole,
              ),
            ),
            if (workflow.capabilities.isNotEmpty)
              (
                t.catalogStepsLabel,
                _WorkflowSteps(capabilities: workflow.capabilities),
              ),
            if (skills.isNotEmpty)
              (t.catalogSkillsLabel, CatalogChips(names: skills)),
            if (workflow.policy.requiredRuleNames.isNotEmpty)
              (
                t.catalogRulesLabel,
                CatalogChips(names: workflow.policy.requiredRuleNames),
              ),
            if (workflow.policy.qualityGates.isNotEmpty)
              (
                t.catalogGatesLabel,
                CatalogDetailText(
                  workflow.policy.qualityGates
                      .map((gate) => gate.toLabel(t))
                      .join(' · '),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Los pasos en orden, con su rol.
class _WorkflowSteps extends StatelessWidget {
  const _WorkflowSteps({required this.capabilities});

  final List<WorkflowCapability> capabilities;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: 3,
    children: [
      ...capabilities.indexed.map(
        (entry) => Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${entry.$1 + 1}  ',
                style: CatalogMetaStyle.accent,
              ),
              TextSpan(text: entry.$2.title),
              if (entry.$2.role.isNotEmpty)
                TextSpan(
                  text: ' · ${entry.$2.role}',
                  style: CatalogMetaStyle.soft,
                ),
            ],
          ),
          style: const TextStyle(fontSize: 12),
        ),
      ),
    ],
  );
}

extension WorkflowKindLabel on WorkflowKind {
  String toLabel(AppLocalizations t) => switch (this) {
    WorkflowKind.general => t.workflowKindGeneral,
    WorkflowKind.bug => t.workflowKindBug,
    WorkflowKind.migration => t.workflowKindMigration,
    WorkflowKind.roadmap => t.workflowKindRoadmap,
  };
}

extension WorkflowQualityGateLabel on WorkflowQualityGate {
  String toLabel(AppLocalizations t) => switch (this) {
    WorkflowQualityGate.analysis => t.workflowGateAnalysis,
    WorkflowQualityGate.focusedTests => t.workflowGateFocusedTests,
    WorkflowQualityGate.compatibility => t.workflowGateCompatibility,
    WorkflowQualityGate.regression => t.workflowGateRegression,
  };
}
