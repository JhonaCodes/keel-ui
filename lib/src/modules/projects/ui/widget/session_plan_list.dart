import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_view.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_ticket_group.dart';
import 'package:keel_ui/src/modules/projects/model/plan/session_plan_state.dart';
import 'package:keel_ui/src/modules/projects/model/plan/session_plan_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/plan/plan_presentation.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/plan/plan_task_detail_panel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_plan_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El plan de trabajo de una sesión, colgando de ella en el sidebar.
///
/// Los pasos del workflow (`3/7`) dicen QUIÉN sigue; esto dice QUÉ falta de
/// lo que se acordó. El encabezado es la fila de la sesión («nombre 3/9»);
/// debajo va la barra de avance (verde lo hecho, dorado lo que corre) y una
/// línea por tarea: las sueltas arriba y el resto agrupado por ticket.
///
/// Un clic abre el detalle de la tarea en el panel lateral. Nunca la marca:
/// eso es un botón del detalle.
class SessionPlanList extends StatelessWidget {
  const SessionPlanList({
    super.key,
    required this.project,
    required this.session,
  });

  final Project project;
  final Session session;

  @override
  Widget build(BuildContext context) {
    if (session.plan.isEmpty) return const SizedBox.shrink();
    return ReactiveViewModelBuilder<SessionPlanViewModel, SessionPlanState>(
      viewmodel: SessionPlanService.instance.notifier,
      build: (state, plans, keep) =>
          _PlanBody(view: plans.planViewOf(project, session)),
    );
  }
}

class _PlanBody extends StatelessWidget {
  const _PlanBody({required this.view});

  final SessionPlanView view;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2, bottom: 8),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _PlanProgressBar(view: view),
        ...view.loose.map((task) => _PlanTaskRow(view: view, task: task)),
        ...view.groups.map(
          (group) => _PlanGroupSection(view: view, group: group),
        ),
        if (view.isComplete) _PlanClosingLine(view: view),
      ],
    ),
  );
}

/// La barra de 3 px bajo el encabezado: verde lo hecho, dorado lo que corre.
class _PlanProgressBar extends StatelessWidget {
  const _PlanProgressBar({required this.view});

  final SessionPlanView view;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      PlanMetrics.groupIndent,
      0,
      PlanMetrics.trailingInset,
      6,
    ),
    child: _SplitBar(
      done: view.doneRatio,
      running: view.runningRatio,
      height: PlanMetrics.barHeight,
    ),
  );
}

/// Una barra fina con dos tramos: lo hecho y, a continuación, lo que corre.
class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.done, required this.height, this.running = 0});

  final double done;
  final double running;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: SizedBox(
      height: height,
      child: ColoredBox(
        color: AppColors.raise,
        child: Stack(
          fit: .expand,
          children: [
            _BarSpan(fraction: done + running, color: AppColors.brass),
            _BarSpan(fraction: done, color: AppColors.added),
          ],
        ),
      ),
    ),
  );
}

class _BarSpan extends StatelessWidget {
  const _BarSpan({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: .centerLeft,
    widthFactor: fraction.clamp(0, 1),
    child: ColoredBox(color: color),
  );
}

class _PlanGroupSection extends StatelessWidget {
  const _PlanGroupSection({required this.view, required this.group});

  final SessionPlanView view;
  final PlanTicketGroup group;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _PlanGroupHeader(
          group: group,
          onToggle: () => SessionPlanService.instance.notifier.toggleGroup(
            view.sessionId,
            group,
          ),
          // Un clic en el encabezado despliega el grupo y abre su sesión.
          onOpen: () => SessionPlanService.instance.notifier.openGroup(
            view.projectId,
            view.sessionId,
            group,
          ),
        ),
        if (!group.isCollapsed)
          ...group.tasks.map((task) => _PlanTaskRow(view: view, task: task)),
      ],
    ),
  );
}

/// «▾ **CON-2798** allowEnquiries 2/4 ▬»: la flecha lo pliega; el resto
/// abre el chat de la sesión.
class _PlanGroupHeader extends StatelessWidget {
  const _PlanGroupHeader({
    required this.group,
    required this.onToggle,
    required this.onOpen,
  });

  final PlanTicketGroup group;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => _HoverRow(
    onTap: onOpen,
    padding: const EdgeInsets.fromLTRB(
      PlanMetrics.groupIndent - 16,
      5,
      PlanMetrics.trailingInset,
      5,
    ),
    margin: const EdgeInsets.only(left: 16),
    child: DefaultTextStyle.merge(
      style: const TextStyle(
        fontSize: PlanMetrics.rowSize,
        color: AppColors.inkSoft,
      ),
      child: Row(
        spacing: 7,
        children: [
          _GroupChevron(collapsed: group.isCollapsed, onTap: onToggle),
          Text(
            group.ticketKey,
            maxLines: 1,
            style: const TextStyle(color: AppColors.ink, fontWeight: .w600),
          ),
          Expanded(child: Text(group.topic, maxLines: 1, overflow: .ellipsis)),
          Text(
            AppLocalizations.of(
              context,
            ).sidebarPlanProgress(group.done, group.total),
            maxLines: 1,
            style: const TextStyle(fontSize: PlanMetrics.smallSize),
          ),
          SizedBox(
            width: PlanMetrics.groupBarWidth,
            child: _SplitBar(
              done: group.doneRatio,
              height: PlanMetrics.barHeight,
            ),
          ),
        ],
      ),
    ),
  );
}

/// La flecha del grupo: su propio blanco, para plegar sin abrir la sesión.
class _GroupChevron extends StatelessWidget {
  const _GroupChevron({required this.collapsed, required this.onTap});

  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    customBorder: AppRadius.control.smoothBorder(),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      child: Text(collapsed ? PlanGlyphs.closed : PlanGlyphs.open),
    ),
  );
}

/// Una tarea en una línea: estado, el verbo corto (y «· v2»), la sigla de
/// quien la hace y cuánto tardó.
class _PlanTaskRow extends StatelessWidget {
  const _PlanTaskRow({required this.view, required this.task});

  final SessionPlanView view;
  final PlanTaskView task;

  Future<void> _openDetail(BuildContext context) async {
    // El chat de la sesión queda abierto detrás del detalle.
    WorkspaceService.instance.notifier.openSession(
      view.projectId,
      view.sessionId,
    );
    final plans = SessionPlanService.instance.notifier
      ..select(view.sessionId, task.item.id);
    await showFormPanel<void>(
      context,
      width: PlanMetrics.detailWidth,
      child: PlanTaskDetailPanel(
        projectId: view.projectId,
        sessionId: view.sessionId,
        itemId: task.item.id,
      ),
    );
    plans.deselect(view.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isSelected = view.selectedItemId == task.item.id;
    return _HoverRow(
      onTap: () => _openDetail(context),
      isSelected: isSelected,
      padding: const EdgeInsets.fromLTRB(
        PlanMetrics.taskIndent - 16,
        5,
        PlanMetrics.trailingInset,
        5,
      ),
      margin: const EdgeInsets.only(left: 16),
      child: Row(
        spacing: 8,
        children: [
          SizedBox(
            width: PlanMetrics.glyphWidth,
            child: Text(
              task.status.glyph,
              textAlign: .center,
              style: TextStyle(
                fontSize: PlanMetrics.smallSize,
                color: task.status.ink,
              ),
            ),
          ),
          Expanded(child: _PlanTaskTitle(task: task)),
          if (task.owner case final owner?)
            AgentBadge(badge: owner, size: PlanMetrics.badgeSize),
          SizedBox(
            width: PlanMetrics.durationWidth,
            child: Text(
              task.toDurationLabel(t),
              maxLines: 1,
              textAlign: .right,
              overflow: .clip,
              style: TextStyle(
                fontSize: PlanMetrics.tinySize,
                color: task.status.durationInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «Planificar · v2»: el verbo en tinta, la versión apagada.
class _PlanTaskTitle extends StatelessWidget {
  const _PlanTaskTitle({required this.task});

  final PlanTaskView task;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: task.item.text,
    waitDuration: const Duration(milliseconds: 600),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: task.title),
          TextSpan(
            text: task.toVersionLabel(AppLocalizations.of(context)),
            style: const TextStyle(color: AppColors.inkFaint),
          ),
        ],
      ),
      maxLines: 1,
      overflow: .ellipsis,
      style: TextStyle(
        fontSize: PlanMetrics.rowSize,
        color: task.status.titleInk,
        decoration: task.status.decoration,
        decorationColor: AppColors.inkFaint,
      ),
    ),
  );
}

/// «plan completo» o «plan cerrado · 2 descartados».
class _PlanClosingLine extends StatelessWidget {
  const _PlanClosingLine({required this.view});

  final SessionPlanView view;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(PlanMetrics.taskIndent, 4, 8, 0),
    child: Text(
      view.toClosingLabel(AppLocalizations.of(context)),
      maxLines: 1,
      overflow: .ellipsis,
      style: TextStyle(fontSize: PlanMetrics.smallSize, color: view.closingInk),
    ),
  );
}

/// Una fila que se pulsa: fondo al pasar el mouse y, elegida, levantada con
/// el filo dorado a la izquierda.
class _HoverRow extends StatelessWidget {
  const _HoverRow({
    required this.onTap,
    required this.padding,
    required this.margin,
    required this.child,
    this.isSelected = false,
  });

  final VoidCallback onTap;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Widget child;
  final bool isSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Material(
      color: isSelected ? AppColors.raise : Colors.transparent,
      shape: AppRadius.control.smoothBorder(),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.panel,
        customBorder: AppRadius.control.smoothBorder(),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: isSelected
                ? const Border(
                    left: BorderSide(
                      color: AppColors.brass,
                      width: PlanMetrics.selectedEdge,
                    ),
                  )
                : null,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}
