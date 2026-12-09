import 'package:flutter/material.dart';

import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/dock/model/dock_signals.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_header.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/workflow_progress_panel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// El estado del flujo de la sesión abierta, en la columna derecha: lo que
/// antes vivía como panel fijo dentro de la sesión. Qué mostrar lo decide
/// [DockViewModel.flowContent].
class FlowDockView extends StatelessWidget {
  const FlowDockView({super.key, required this.content});

  final FlowContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        DockHeader(
          title: AppLocalizations.of(context).dockFlowTitle,
          pill: switch (content) {
            FlowRunning(:final project, :final session, :final workflow) =>
              _SessionPill(
                project: project,
                session: session,
                workflow: workflow,
              ),
            FlowWithoutWorkflow(:final project, :final session) => _SessionPill(
              project: project,
              session: session,
            ),
            FlowNoSession() => null,
          },
        ),
        Expanded(
          child: switch (content) {
            final FlowRunning flow => _FlowBody(flow: flow),
            FlowWithoutWorkflow() => const _FlowEmpty(hasSession: true),
            FlowNoSession() => const _FlowEmpty(hasSession: false),
          },
        ),
      ],
    );
  }
}

class _FlowBody extends StatelessWidget {
  const _FlowBody({required this.flow});

  final FlowRunning flow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (flow.needsYou case final NeedsYou pending)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: _NeedsYouCard(flow: flow, pending: pending),
          ),
        Expanded(
          child: WorkflowProgressPanel(
            project: flow.project,
            session: flow.session,
            workflow: flow.workflow,
            members: flow.members,
          ),
        ),
      ],
    );
  }
}

/// La sesión cuyo flujo se ve; un clic lista las del proyecto para cambiar.
class _SessionPill extends StatelessWidget {
  const _SessionPill({
    required this.project,
    required this.session,
    this.workflow,
  });

  final Project project;
  final Session session;
  final Workflow? workflow;

  @override
  Widget build(BuildContext context) {
    final flowName = workflow?.name;
    return PopupMenuButton<String>(
      tooltip: AppLocalizations.of(context).dockFlowPickSession,
      onSelected: (sessionId) =>
          WorkspaceService.instance.notifier.openSession(project.id, sessionId),
      itemBuilder: (context) => [
        ...project.sessions.map(
          (entry) => CheckedPopupMenuItem<String>(
            value: entry.id,
            checked: entry.id == session.id,
            child: Text(entry.title),
          ),
        ),
      ],
      child: DockPill(
        label: flowName == null
            ? '${session.shortTitle} ▾'
            : '${session.shortTitle} · $flowName ▾',
      ),
    );
  }
}

/// Lo que te espera para seguir, arriba de todo y con su acción a mano.
class _NeedsYouCard extends StatelessWidget {
  const _NeedsYouCard({required this.flow, required this.pending});

  final FlowRunning flow;
  final NeedsYou pending;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final dock = DockService.instance.notifier;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AppColors.brass.withValues(alpha: 0.10),
          AppColors.panel,
        ),
        border: Border.all(color: AppColors.brass),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            pending.kind.toTitle(t),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: .w600,
              color: AppColors.brass,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pending.kind == NeedsYouKind.plan ? t.dockPlanReady : pending.text,
            style: const TextStyle(fontSize: 13, color: AppColors.ink),
          ),
          if (pending.kind != NeedsYouKind.question) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _CardButton(
                  label: pending.kind == NeedsYouKind.plan
                      ? t.dockImplementPlan
                      : t.dockAllowOnce,
                  primary: true,
                  onPressed: () =>
                      dock.answerNeedsYou(flow, pending, allow: true),
                ),
                if (pending.kind == NeedsYouKind.decisionPermission)
                  _CardButton(
                    label: t.dockAllowSession,
                    onPressed: () => dock.answerNeedsYou(
                      flow,
                      pending,
                      allow: true,
                      wholeSession: true,
                    ),
                  ),
                _CardButton(
                  label: pending.kind == NeedsYouKind.plan
                      ? t.dockKeepPlanning
                      : t.dockDeny,
                  onPressed: () =>
                      dock.answerNeedsYou(flow, pending, allow: false),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

extension on NeedsYouKind {
  String toTitle(AppLocalizations t) => switch (this) {
    NeedsYouKind.turnPermission ||
    NeedsYouKind.decisionPermission => t.dockNeedsPermission,
    NeedsYouKind.approval => t.dockNeedsApproval,
    NeedsYouKind.question => t.dockNeedsDecision,
    NeedsYouKind.plan => t.dockNeedsPlan,
  };
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: primary ? AppColors.brass : AppColors.raise,
        foregroundColor: primary ? AppColors.onBrass : AppColors.ink,
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
          side: BorderSide(
            color: primary ? AppColors.brass : AppColors.userBubbleBorder,
          ),
        ),
        textStyle: TextStyle(fontSize: 12, fontWeight: primary ? .w600 : .w400),
      ),
      child: Text(label),
    );
  }
}

/// Sin flujo que mostrar: no hay sesión abierta, o la sesión no corre uno.
class _FlowEmpty extends StatelessWidget {
  const _FlowEmpty({required this.hasSession});

  final bool hasSession;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              hasSession ? t.dockFlowEmptyTitle : t.dockFlowNoSessionTitle,
              textAlign: .center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: .w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasSession ? t.dockFlowEmptyBody : t.dockFlowNoSessionBody,
              textAlign: .center,
              style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
