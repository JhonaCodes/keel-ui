import 'package:flutter/material.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_localizations_validation.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/agent_engine_presentation.dart';
import 'package:keel_ui/src/modules/knowledge/ui/screen/knowledge_base_form_screen.dart';
import 'package:keel_ui/src/modules/projects/model/flow_progress.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/member_engine_panel.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/step_engines_panel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/rules/ui/screen/rule_form_screen.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/provider_credential_card.dart';

/// El estado del flujo de una sesión, como lo muestra la vista «Flow» de la
/// columna derecha: resumen, pasos y requisitos. Todo lo que dibuja lo
/// calcula [ProjectsViewModel.flowProgressOf]; acá solo se compone y se
/// delegan las acciones.
class WorkflowProgressPanel extends StatelessWidget {
  const WorkflowProgressPanel({
    super.key,
    required this.project,
    required this.session,
    required this.workflow,
    required this.members,
  });

  final Project project;
  final Session? session;
  final Workflow workflow;
  final List<AgentProfile> members;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final progress = ProjectsService.instance.notifier.flowProgressOf(
      project,
      session,
      workflow,
      members,
      l10n: AppLocalizationsValidation(t),
    );
    final actions = _FlowActions(
      project: project,
      session: session,
      workflow: workflow,
      members: members,
      progress: progress,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      children: [
        _FlowSummary(progress: progress),
        const SizedBox(height: 12),
        if (progress.preflightError.isNotEmpty)
          _PanelNote(t.dockFlowPreflightBlocked(progress.preflightError)),
        ...progress.steps.map(
          (step) => _CapabilityRow(
            step: step,
            actions: actions,
            phase: progress.phase,
          ),
        ),
        if (progress.skills.isNotEmpty) ...[
          _FoldHead(label: t.dockFlowSkills),
          ...progress.skills.map(
            (requirement) => _BulletRow(requirement: requirement),
          ),
        ],
        _FoldHead(
          label: t.dockFlowKnowledge,
          onAdd: () => actions.addKnowledge(context),
        ),
        ...progress.knowledge.map(
          (requirement) => _BulletRow(
            requirement: requirement,
            onRemove: () => ProjectsService.instance.notifier
                .removeKnowledgeBase(project.id, requirement.name),
          ),
        ),
        _FoldHead(
          label: t.dockFlowRules,
          onAdd: () => actions.addRule(context),
        ),
        ...progress.rules.map(
          (requirement) => _BulletRow(
            requirement: requirement,
            onRemove: () => ProjectsService.instance.notifier.removeRule(
              project.id,
              requirement.name,
            ),
          ),
        ),
        ...progress.credentialProviders.map(
          (provider) =>
              ProviderCredentialCard(provider: provider, compact: true),
        ),
      ],
    );
  }
}

/// Las acciones de los pasos: abren un diálogo o un panel y, con lo que se
/// eligió, llaman al ViewModel. No deciden nada por su cuenta.
class _FlowActions {
  const _FlowActions({
    required this.project,
    required this.session,
    required this.workflow,
    required this.members,
    required this.progress,
  });

  final Project project;
  final Session? session;
  final Workflow workflow;
  final List<AgentProfile> members;
  final FlowProgress progress;

  ProjectsViewModel get _projects => ProjectsService.instance.notifier;

  Future<void> assignAgent(BuildContext context, FlowStep step) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => _PickDialog(
        title: AppLocalizations.of(
          context,
        ).panelAgentForNode(step.capability.title),
        note: AppLocalizations.of(context).panelOverrideScope(project.name),
        options: [
          _PickOption(
            value: '',
            label: AppLocalizations.of(
              context,
            ).dockFlowUseDefaultRole(step.capability.role),
          ),
          ...members.map(
            (member) => _PickOption(
              value: member.id,
              label: '@${member.name} · ${member.role}',
            ),
          ),
        ],
      ),
    );
    if (picked == null) return;
    _projects.setWorkflowNodeAssignment(
      project.id,
      workflow.id,
      step.capability.id,
      picked.isEmpty ? null : picked,
    );
  }

  Future<void> changeSharedRole(BuildContext context, FlowStep step) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => _PickDialog(
        title: AppLocalizations.of(context).panelChangeSharedDefault,
        note: AppLocalizations.of(
          context,
        ).panelSharedChangeScope(workflow.name),
        options: _projects
            .sharedRolesOf(members)
            .map((role) => _PickOption(value: role, label: role))
            .toList(),
      ),
    );
    if (picked == null) return;
    _projects.setCapabilityRole(workflow, progress, step.capability.id, picked);
  }

  Future<void> tuneEngine(BuildContext context, FlowStep step) async {
    final owner = step.owner;
    if (owner == null) return;
    await openMemberEnginePanel(context, project: project, member: owner);
  }

  Future<void> editStepEngines(BuildContext context, FlowStep step) async {
    final owner = step.owner;
    if (owner == null) return;
    await openStepEnginesPanel(
      context,
      project: project,
      member: owner,
      workflowId: workflow.id,
      stepId: step.capability.id,
      stepTitle: step.toTitle(AppLocalizations.of(context)),
    );
  }

  Future<void> activate(BuildContext context, FlowStep step) async {
    final open = session;
    if (open == null) return;
    final error = await _projects.activateWorkflowCapability(
      project.id,
      open.id,
      step.capability.id,
    );
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> approve(BuildContext context, FlowStep step) async {
    final open = session;
    if (open == null) return;
    final error = await _projects.approveWorkflowCapability(
      project.id,
      open.id,
      step.capability.id,
    );
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> addRule(BuildContext context) async {
    final rules = _projects.rulesMissingFrom(project);
    if (rules.isEmpty) return openRuleFormScreen(context);
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => _PickDialog(
        title: AppLocalizations.of(context).panelAddRule,
        options: rules
            .map((name) => _PickOption(value: name, label: name))
            .toList(),
      ),
    );
    if (picked != null) _projects.addRule(project.id, picked);
  }

  Future<void> addKnowledge(BuildContext context) async {
    final bases = _projects.knowledgeMissingFrom(project);
    if (bases.isEmpty) return openKnowledgeBaseFormScreen(context);
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => _PickDialog(
        title: AppLocalizations.of(context).panelAddKnowledge,
        options: bases
            .map((name) => _PickOption(value: name, label: name))
            .toList(),
      ),
    );
    if (picked != null) _projects.addKnowledgeBase(project.id, picked);
  }
}

class _PickOption {
  const _PickOption({required this.value, required this.label});

  final String value;
  final String label;
}

/// Un diálogo de elegir una opción de una lista, con una nota opcional.
class _PickDialog extends StatelessWidget {
  const _PickDialog({required this.title, required this.options, this.note});

  final String title;
  final List<_PickOption> options;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: Text(title),
      children: [
        if (note case final String text)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ...options.map(
          (option) => SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(option.value),
            child: Text(option.label),
          ),
        ),
      ],
    );
  }
}

/// Textos y colores de cada estado: presentación, no lógica.
extension on FlowStepState {
  String toLabel(AppLocalizations t) => switch (this) {
    FlowStepState.done => t.panelStateDone,
    FlowStepState.current => t.panelStateCurrent,
    FlowStepState.pending => t.panelStatePending,
    FlowStepState.blocked => t.panelStateBlocked,
    FlowStepState.available => t.panelStateAvailable,
    FlowStepState.notRequired => t.panelStateNotRequired,
  };

  Color get segmentColor => switch (this) {
    FlowStepState.done => AppColors.added,
    FlowStepState.current => AppColors.brass,
    FlowStepState.blocked => AppColors.removed,
    FlowStepState.pending ||
    FlowStepState.available ||
    FlowStepState.notRequired => AppColors.rule,
  };
}

extension on FlowPhase {
  String toLabel(AppLocalizations t) => switch (this) {
    FlowPhase.running => t.dockFlowRunning,
    FlowPhase.waiting => t.dockFlowWaiting,
    FlowPhase.idle => t.dockFlowIdle,
    FlowPhase.finished => t.dockFlowFinished,
  };
}

extension on FlowStep {
  /// El título del paso; los nodos sin título propio se titulan por su tipo.
  String toTitle(AppLocalizations t) => switch (nodeKind) {
    WorkNodeKind.triage => t.nodeKindTriage,
    WorkNodeKind.impact => t.nodeKindImpact,
    WorkNodeKind.implementation => t.nodeKindImplementation,
    WorkNodeKind.verification => t.nodeKindVerification,
    WorkNodeKind.custom || null => capability.title,
  };

  String toWhoLine(AppLocalizations t) => [
    owner?.name ?? t.panelNoAgentForRole(capability.role),
    recovering ? t.dockFlowRecovering : state.toLabel(t),
  ].join(' · ');
}

extension on AgentProfile {
  String toEngineLabel() => primaryEngine.toEngineLabel();
}

extension on List<AgentProfile> {
  String toChainLabel(AppLocalizations t) => [
    for (final running in this) running.primaryEngine,
  ].toChainLabel(none: t.engineChainNone);
}

extension on double {
  String toUsd() => 'US\$ ${toStringAsFixed(2)}';
}

/// «5 de 7 pasos · corriendo», la barra con un segmento por paso y los
/// datos del caso.
class _FlowSummary extends StatelessWidget {
  const _FlowSummary({required this.progress});

  final FlowProgress progress;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          spacing: 8,
          children: [
            // At the dock's minimum width both phrases may not fit: the
            // count gives way and the phase stays whole.
            Expanded(
              child: Text(
                t.dockFlowStepsOf(progress.doneCount, progress.totalCount),
                maxLines: 1,
                overflow: .ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: .w600,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              progress.phase.toLabel(t),
              style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ...progress.countedStates.indexed.map(
              (entry) => Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(left: entry.$1 == 0 ? 0 : 3),
                  decoration: BoxDecoration(
                    color: entry.$2.segmentColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 14,
          children: [
            _Fact(text: t.dockFlowSpent(progress.costUsd.toUsd())),
            _Fact(text: t.dockFlowAudits(progress.audits)),
            _Fact(text: t.dockFlowRecoveries(progress.recoveries)),
          ],
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
  );
}

/// El encabezado de una sección al pie (skills, conocimiento, reglas), con
/// su «+» cuando se puede agregar.
class _FoldHead extends StatelessWidget {
  const _FoldHead({required this.label, this.onAdd});

  final String label;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
            ),
          ),
          if (onAdd case final VoidCallback add)
            IconButton(
              tooltip: AppLocalizations.of(context).panelAddToProject,
              onPressed: add,
              icon: const Icon(Icons.add, size: 15),
              color: AppColors.inkSoft,
              constraints: const BoxConstraints.tightFor(width: 26, height: 26),
              padding: .zero,
            ),
        ],
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({
    required this.step,
    required this.actions,
    required this.phase,
  });

  /// Si el flujo corre, espera al dueño o está en pausa: decide el ícono del
  /// paso en curso.
  final FlowPhase phase;

  final FlowStep step;
  final _FlowActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final skipped = step.state == FlowStepState.notRequired;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                const SizedBox(height: 7),
                _StateGlyph(
                  state: step.state,
                  recovering: step.recovering,
                  phase: phase,
                ),
                if (!step.isLast)
                  const Expanded(
                    child: VerticalDivider(width: 1, color: AppColors.rule),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    step.toTitle(t),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: step.state == FlowStepState.current
                          ? .w600
                          : .w400,
                      color: skipped ? AppColors.inkSoft : AppColors.ink,
                      decoration: skipped ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.inkFaint,
                    ),
                  ),
                  InkWell(
                    onTap: step.canEdit
                        ? () => actions.assignAgent(context, step)
                        : null,
                    child: Text(
                      step.toWhoLine(t),
                      style: TextStyle(
                        fontSize: 12,
                        color: step.owner == null
                            ? AppColors.removed
                            : AppColors.inkSoft,
                      ),
                    ),
                  ),
                  if (step.engine case final AgentProfile engine)
                    InkWell(
                      onTap: step.canEdit
                          ? () => actions.tuneEngine(context, step)
                          : null,
                      child: Text(
                        engine.toEngineLabel(),
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: step.isTuned
                              ? AppColors.brass
                              : AppColors.inkSoft,
                        ),
                      ),
                    ),
                  if (step.fallbacks.isNotEmpty)
                    _SmallNote(
                      text: t.dockFlowFallbacks(step.fallbacks.toChainLabel(t)),
                    ),
                  if (step.capability.executor ==
                      WorkflowExecutor.manualApproval)
                    _SmallNote(text: t.panelExecutorManualApproval),
                  if (step.canApprove)
                    TextButton.icon(
                      onPressed: () => actions.approve(context, step),
                      icon: const Icon(Icons.verified_outlined, size: 15),
                      label: Text(t.panelApproveAndContinue),
                    ),
                  if (step.consultedNames.isNotEmpty)
                    _SmallNote(
                      text: t.panelConsultedTo(step.consultedNames.join(', ')),
                    ),
                  if (step.gates.isNotEmpty)
                    _SmallNote(text: 'gates · ${step.gates.join(', ')}'),
                  if (step.hasCoverage)
                    _SmallNote(
                      text: t.panelCoverageMatrix(
                        step.coverageResolved,
                        step.coverageTotal,
                      ),
                    ),
                  ...step.findings.map(
                    (finding) => _FindingNote(text: finding.evidence.summary),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: .end,
              children: [
                if (step.state == FlowStepState.available)
                  _ActivatePill(
                    label: t.dockFlowActivate,
                    onTap: () => actions.activate(context, step),
                  ),
                if (step.canEdit)
                  _StepMenu(
                    onAssign: () => actions.assignAgent(context, step),
                    onSharedRole: () => actions.changeSharedRole(context, step),
                    onTuneEngine: () => actions.tuneEngine(context, step),
                    onStepEngines: () => actions.editStepEngines(context, step),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// El círculo de estado de un paso: hecho, en curso, recuperándose,
/// pendiente, bloqueado, opcional o no requerido, cada uno con forma propia.
class _StateGlyph extends StatelessWidget {
  const _StateGlyph({
    required this.state,
    required this.recovering,
    required this.phase,
  });

  final FlowStepState state;
  final bool recovering;
  final FlowPhase phase;

  @override
  Widget build(BuildContext context) {
    return switch ((state, phase)) {
      // El paso en curso solo gira si el flujo corre: en pausa muestra pausa
      // y esperándote muestra que espera una respuesta tuya.
      (FlowStepState.current, FlowPhase.idle) => const _Glyph(
        border: AppColors.inkSoft,
        child: Icon(Icons.pause, size: 12, color: AppColors.inkSoft),
      ),
      (FlowStepState.current, FlowPhase.waiting) => const _Glyph(
        border: AppColors.brass,
        child: Icon(Icons.question_mark, size: 11, color: AppColors.brass),
      ),
      (FlowStepState.current, FlowPhase.finished) => const _Glyph(
        tint: AppColors.added,
        child: Icon(Icons.check, size: 12, color: AppColors.added),
      ),
      (FlowStepState.current, FlowPhase.running) => SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: recovering ? AppColors.removed : AppColors.brass,
        ),
      ),
      (FlowStepState.done, _) => const _Glyph(
        tint: AppColors.added,
        child: Icon(Icons.check, size: 12, color: AppColors.added),
      ),
      (FlowStepState.blocked, _) => const _Glyph(
        fill: AppColors.removed,
        child: Text(
          '!',
          style: TextStyle(
            fontSize: 11,
            fontWeight: .w700,
            color: AppColors.ink,
          ),
        ),
      ),
      (FlowStepState.pending, _) => const _Glyph(border: AppColors.inkSoft),
      (FlowStepState.available, _) => const _Glyph(border: AppColors.brass),
      (FlowStepState.notRequired, _) => const _Glyph(
        border: AppColors.inkFaint,
      ),
    };
  }
}

/// Un círculo de 20: relleno, tinte translúcido o borde.
class _Glyph extends StatelessWidget {
  const _Glyph({this.fill, this.tint, this.border, this.child});

  final Color? fill;

  /// Color que se mezcla al 24 % sobre el fondo del panel.
  final Color? tint;
  final Color? border;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final outline = border;
    final wash = tint;
    return Container(
      width: 20,
      height: 20,
      alignment: .center,
      decoration: BoxDecoration(
        shape: .circle,
        color:
            fill ??
            (wash == null
                ? AppColors.panel
                : Color.alphaBlend(
                    wash.withValues(alpha: 0.24),
                    AppColors.panel,
                  )),
        border: outline == null ? null : Border.all(color: outline, width: 1.5),
      ),
      child: child,
    );
  }
}

class _ActivatePill extends StatelessWidget {
  const _ActivatePill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.brass),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.brass),
        ),
      ),
    );
  }
}

/// El menú ⋯ de un paso: cambiar el agente, el rol por defecto, el modelo o
/// los motores propios del paso.
class _StepMenu extends StatelessWidget {
  const _StepMenu({
    required this.onAssign,
    required this.onSharedRole,
    required this.onTuneEngine,
    required this.onStepEngines,
  });

  final VoidCallback onAssign;
  final VoidCallback onSharedRole;
  final VoidCallback onTuneEngine;
  final VoidCallback onStepEngines;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PopupMenuButton<VoidCallback>(
      tooltip: t.dockFlowStepOptions,
      icon: const Icon(Icons.more_horiz, size: 16),
      iconColor: AppColors.inkFaint,
      padding: .zero,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(value: onAssign, child: Text(t.dockFlowChangeAgent)),
        PopupMenuItem(
          value: onSharedRole,
          child: Text(t.panelChangeDefaultRole),
        ),
        PopupMenuItem(value: onTuneEngine, child: Text(t.dockFlowTuneModel)),
        PopupMenuItem(value: onStepEngines, child: Text(t.dockFlowStepEngines)),
      ],
    );
  }
}

class _SmallNote extends StatelessWidget {
  const _SmallNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    ),
  );
}

/// Una falla del paso: la que la autorrecuperación está atendiendo.
class _FindingNote extends StatelessWidget {
  const _FindingNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      crossAxisAlignment: .start,
      children: [
        const Text(
          '↻ ',
          style: TextStyle(fontSize: 12, color: AppColors.removed),
        ),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: .ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
          ),
        ),
      ],
    ),
  );
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.requirement, this.onRemove});

  final FlowRequirement requirement;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tone = requirement.missing ? AppColors.removed : AppColors.inkSoft;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              requirement.name,
              overflow: .ellipsis,
              style: TextStyle(fontSize: 12.5, color: tone),
            ),
          ),
          if (requirement.required)
            Tooltip(
              message: t.panelRequiredByWorkflow,
              child: const Icon(
                Icons.lock_outline,
                size: 12,
                color: AppColors.inkFaint,
              ),
            ),
          if (requirement.missing)
            Tooltip(
              message: t.panelMissingBlocksPreflight,
              child: const Icon(
                Icons.error_outline,
                size: 13,
                color: AppColors.removed,
              ),
            ),
          if (requirement.removable)
            IconButton(
              tooltip: t.panelRemoveFromProject,
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 13),
              color: AppColors.inkFaint,
              constraints: const BoxConstraints.tightFor(width: 26, height: 26),
              padding: .zero,
            ),
        ],
      ),
    );
  }
}

class _PanelNote extends StatelessWidget {
  const _PanelNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
    ),
  );
}
