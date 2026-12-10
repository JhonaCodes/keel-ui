import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_status.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_view.dart';
import 'package:keel_ui/src/modules/projects/model/plan/session_plan_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/plan/plan_presentation.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_plan_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El detalle de una tarea del plan, en el panel lateral: el texto completo
/// bien formateado, el ticket con su enlace, quién la hace, en qué paso del
/// flujo va, cuándo empezó, qué usa y lo último que dijo el agente. Abajo,
/// las acciones: descartar (en el menú), copiar, marcarla completa y «Ir al
/// paso en el hilo».
///
/// Sigue al plan en vivo: si la tarea termina con el panel abierto, el
/// panel lo muestra.
class PlanTaskDetailPanel extends StatelessWidget {
  const PlanTaskDetailPanel({
    super.key,
    required this.projectId,
    required this.sessionId,
    required this.itemId,
  });

  final String projectId;
  final String sessionId;
  final String itemId;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<ProjectsViewModel, ProjectsState>(
        viewmodel: ProjectsService.instance.notifier,
        build: (projects, viewmodel, keep) => switch (SessionPlanService
            .instance
            .notifier
            .detailOf(projects.projects, projectId, sessionId, itemId)) {
          (:final plan, :final task) => _DetailLayout(plan: plan, task: task),
          null => const SizedBox.shrink(),
        },
      );
}

class _DetailLayout extends StatelessWidget {
  const _DetailLayout({required this.plan, required this.task});

  final SessionPlanView plan;
  final PlanTaskView task;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.raise,
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 14,
              children: [
                _DetailTitle(task: task),
                if (plan.workDir.isNotEmpty) _WorkDirLine(path: plan.workDir),
                MarkdownText(
                  task.item.text,
                  color: AppColors.ink,
                  fontSize: 12.5,
                ),
                _DetailFacts(plan: plan, task: task),
                if (task.lastSaid.isNotEmpty) _LastSaidCard(task: task),
              ],
            ),
          ),
        ),
        _DetailActions(plan: plan, task: task),
      ],
    ),
  );
}

/// El worktree de la sesión bajo el título, en una línea y con copiar:
/// para reusarlo (abrirlo, pasárselo a otra sesión).
class _WorkDirLine extends StatefulWidget {
  const _WorkDirLine({required this.path});

  final String path;

  @override
  State<_WorkDirLine> createState() => _WorkDirLineState();
}

class _WorkDirLineState extends State<_WorkDirLine> {
  /// Solo presentación: el ✓ un momento después de copiar.
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.path));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      const Icon(
        Icons.account_tree_outlined,
        size: 14,
        color: AppColors.inkSoft,
      ),
      Expanded(
        child: Tooltip(
          message: widget.path,
          child: Text(
            widget.path,
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
          ),
        ),
      ),
      IconButton(
        tooltip: AppLocalizations.of(context).chatCopy,
        onPressed: _copy,
        iconSize: 14,
        visualDensity: .compact,
        constraints: const BoxConstraints.tightFor(width: 26, height: 26),
        padding: .zero,
        color: _copied ? AppColors.added : AppColors.inkSoft,
        icon: Icon(_copied ? Icons.check : Icons.copy_rounded),
      ),
    ],
  );
}

/// «● Planificar CON-2798 (en curso · 2 min) ×».
class _DetailTitle extends StatelessWidget {
  const _DetailTitle({required this.task});

  final PlanTaskView task;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      _StatusMark(status: task.status),
      Expanded(
        child: Row(
          spacing: 10,
          children: [
            Flexible(
              child: Text(
                task.detailTitle,
                maxLines: 1,
                overflow: .ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: .w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            _StatusPill(task: task),
          ],
        ),
      ),
      IconButton(
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        visualDensity: .compact,
        iconSize: 16,
        color: AppColors.inkSoft,
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    ],
  );
}

/// El punto que late si corre; si no, el signo de su estado.
class _StatusMark extends StatelessWidget {
  const _StatusMark({required this.status});

  final PlanTaskStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    PlanTaskStatus.running => Container(
      width: PlanMetrics.pulse,
      height: PlanMetrics.pulse,
      decoration: BoxDecoration(
        color: AppColors.brass,
        shape: .circle,
        boxShadow: [BoxShadow(color: PlanTones.pulseHalo, spreadRadius: 3)],
      ),
    ),
    PlanTaskStatus.done ||
    PlanTaskStatus.pending ||
    PlanTaskStatus.failed ||
    PlanTaskStatus.discarded => Text(
      status.glyph,
      style: TextStyle(fontSize: 13, color: status.ink),
    ),
  };
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.task});

  final PlanTaskView task;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: ShapeDecoration(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: task.status.pillEdge),
      ),
    ),
    child: Text(
      task.toPillLabel(AppLocalizations.of(context)),
      maxLines: 1,
      style: TextStyle(fontSize: PlanMetrics.tinySize, color: task.status.ink),
    ),
  );
}

/// La grilla de datos: Ticket, Responsable, Paso del flujo, Empezó, Usa.
class _DetailFacts extends StatelessWidget {
  const _DetailFacts({required this.plan, required this.task});

  final SessionPlanView plan;
  final PlanTaskView task;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        if (task.hasTicket)
          _Fact(
            label: t.planDetailTicket,
            child: _TicketValue(task: task),
          ),
        if (task.owner case final owner?)
          _Fact(
            label: t.planDetailOwner,
            child: _OwnerValue(owner: owner),
          ),
        if (task.stepNumber > 0)
          _Fact(
            label: t.planDetailStep,
            child: _FactText(text: task.toStepLabel(t, plan)),
          ),
        if (task.startedAt != null)
          _Fact(
            label: t.planDetailStarted,
            child: _FactText(text: task.toStartedLabel(t, locale)),
          ),
        if (task.toolTotals.isNotEmpty)
          _Fact(
            label: t.planDetailUses,
            child: ToolTotalsStrip(
              totals: task.toolTotals,
              count: task.toolCallCount,
            ),
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 12,
    children: [
      SizedBox(
        width: PlanMetrics.detailLabelWidth,
        child: Text(
          label,
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(
            fontSize: PlanMetrics.rowSize,
            color: AppColors.inkSoft,
          ),
        ),
      ),
      Expanded(child: child),
    ],
  );
}

class _FactText extends StatelessWidget {
  const _FactText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: PlanMetrics.rowSize, color: AppColors.ink),
  );
}

/// «CON-2798 · abrir en Linear ↗».
class _TicketValue extends StatelessWidget {
  const _TicketValue({required this.task});

  final PlanTaskView task;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        task.ticketKey,
        style: const TextStyle(
          fontSize: PlanMetrics.rowSize,
          color: AppColors.ink,
        ),
      ),
      if (task.ticketUrl.isNotEmpty) ...[
        const Text(
          PlanGlyphs.separator,
          style: TextStyle(
            fontSize: PlanMetrics.rowSize,
            color: AppColors.inkFaint,
          ),
        ),
        Flexible(
          child: InkWell(
            onTap: () => SessionPlanService.instance.notifier.openTicket(task),
            customBorder: AppRadius.control.smoothBorder(),
            child: Text(
              task.toTicketLinkLabel(AppLocalizations.of(context)),
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(
                fontSize: PlanMetrics.rowSize,
                color: AppColors.brass,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _OwnerValue extends StatelessWidget {
  const _OwnerValue({required this.owner});

  final ThreadAgentBadge owner;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      AgentBadge(badge: owner, size: 18),
      Flexible(
        child: Text(
          owner.name,
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(
            fontSize: PlanMetrics.rowSize,
            color: AppColors.ink,
          ),
        ),
      ),
    ],
  );
}

/// «▸ Lo último que dijo · 12:31» y el texto.
class _LastSaidCard extends StatelessWidget {
  const _LastSaidCard({required this.task});

  final PlanTaskView task;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.panel,
        shape: 10.smoothBorder(side: const BorderSide(color: AppColors.rule)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.rule)),
            ),
            child: Row(
              spacing: 8,
              children: [
                const Text(
                  PlanGlyphs.closed,
                  style: TextStyle(
                    fontSize: PlanMetrics.rowSize,
                    color: AppColors.inkSoft,
                  ),
                ),
                Expanded(
                  child: Text(
                    t.planDetailLastSaid,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: const TextStyle(
                      fontSize: PlanMetrics.rowSize,
                      fontWeight: .w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Text(
                  task.toLastSaidClock(locale),
                  style: const TextStyle(
                    fontSize: PlanMetrics.smallSize,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: MarkdownText(
              task.lastSaid,
              color: AppColors.ink,
              fontSize: PlanMetrics.rowSize,
            ),
          ),
        ],
      ),
    );
  }
}

/// El pie: «⋯ descartar» a la izquierda; Copiar · ✓ Marcar como completa ·
/// Ir al paso en el hilo a la derecha. Cada botón en una línea.
class _DetailActions extends StatelessWidget {
  const _DetailActions({required this.plan, required this.task});

  final SessionPlanView plan;
  final PlanTaskView task;

  void _goToStep(BuildContext context) {
    Navigator.of(context).maybePop();
    SessionPlanService.instance.notifier.goToStep(plan, task);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final plans = SessionPlanService.instance.notifier;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 6,
        children: [
          _DiscardMenu(
            isEnabled: !task.item.discarded,
            onDiscard: () => plans.discard(plan, task),
          ),
          Expanded(
            child: FittedBox(
              fit: .scaleDown,
              alignment: .centerRight,
              child: Row(
                mainAxisSize: .min,
                spacing: 6,
                children: [
                  _FooterButton(
                    label: t.chatCopy,
                    onPressed: () => plans.copy(task),
                  ),
                  _FooterButton(
                    label: t.planActionComplete,
                    onPressed: task.item.pending
                        ? () => plans.complete(plan, task)
                        : null,
                  ),
                  _FooterButton(
                    label: t.planActionGoToStep,
                    isPrimary: true,
                    onPressed: task.hasStep ? () => _goToStep(context) : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «⋯ descartar»: el menú con la acción que saca la tarea de la mesa.
class _DiscardMenu extends StatelessWidget {
  const _DiscardMenu({required this.isEnabled, required this.onDiscard});

  final bool isEnabled;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PopupMenuButton<VoidCallback>(
      enabled: isEnabled,
      tooltip: t.planActionDiscard,
      onSelected: (action) => action(),
      shape: AppRadius.control.smoothBorder(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: onDiscard,
          height: 32,
          child: Text(
            t.planActionDiscard,
            style: const TextStyle(fontSize: PlanMetrics.rowSize),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          t.planActionMenu,
          maxLines: 1,
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
        ),
      ),
    );
  }
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;

  static const _style = TextStyle(fontFamily: AppFonts.mono, fontSize: 11.5);

  @override
  Widget build(BuildContext context) => isPrimary
      ? FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            visualDensity: .compact,
            minimumSize: const Size(0, 30),
            tapTargetSize: .shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            textStyle: _style.copyWith(fontWeight: .w700),
          ),
          child: Text(label, maxLines: 1),
        )
      : OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            visualDensity: .compact,
            minimumSize: const Size(0, 30),
            tapTargetSize: .shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.userBubbleBorder),
            textStyle: _style,
          ),
          child: Text(label, maxLines: 1),
        );
}
