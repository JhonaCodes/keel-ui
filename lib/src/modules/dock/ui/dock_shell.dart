import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/automode/model/automode_state.dart';
import 'package:keel_ui/src/modules/automode/ui/automode_dock_view.dart';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';
import 'package:keel_ui/src/modules/dock/model/dock_signals.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/dock/ui/view/flow_dock_view.dart';
import 'package:keel_ui/src/modules/dock/ui/view/keel_ai_dock_view.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_toolbar.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approvals_state.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/view/approvals_dock_view.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/widget/approval_toast.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// La ventana partida en dos: a la izquierda todo lo que navega (el
/// Navigator de la app, con sus paneles laterales y diálogos) y a la derecha
/// la columna de Keel AI / Flow con su barra de herramientas.
///
/// Va en `MaterialApp.builder`, FUERA del Navigator, a propósito: así un
/// panel del rail se abre a la izquierda de la columna en vez de taparla, y
/// navegar nunca saca a nadie de la conversación con Keel AI.
class DockShell extends StatefulWidget {
  const DockShell({super.key, required this.child});

  final Widget child;

  @override
  State<DockShell> createState() => _DockShellState();
}

class _DockShellState extends State<DockShell> {
  /// Los dos lados tienen su propio alcance de foco: cada uno recuerda qué
  /// tenía enfocado, y ⌘L salta de uno al otro sin perder el lugar.
  final _workScope = FocusScopeNode(debugLabel: 'work-area');
  final _dockScope = FocusScopeNode(debugLabel: 'dock');

  @override
  void dispose() {
    _workScope.dispose();
    _dockScope.dispose();
    super.dispose();
  }

  /// ⌘L: de la sesión a Keel AI, y de Keel AI de vuelta a donde estabas.
  void _switchComposer() {
    if (_dockScope.hasFocus) {
      _workScope.requestFocus();
      return;
    }
    DockService.instance.notifier.focusKeelAi();
  }

  @override
  Widget build(BuildContext context) {
    final dock = DockService.instance.notifier;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(.keyA, meta: true, shift: true): () =>
            dock.toggle(DockPanel.keelAi),
        const SingleActivator(.keyF, meta: true, shift: true): () =>
            dock.toggle(DockPanel.flow),
        const SingleActivator(.keyL, meta: true): _switchComposer,
      },
      child: Row(
        children: [
          Expanded(
            child: FocusScope(
              node: _workScope,
              child: _WorkArea(child: widget.child),
            ),
          ),
          FocusScope(node: _dockScope, child: const _DockSide()),
        ],
      ),
    );
  }
}

/// El área que navega. Ve su propio ancho como el de la ventana: los
/// paneles laterales miden su lugar con `MediaQuery`, y sin esto se
/// calcularían contra un ancho que incluye la columna.
///
/// Abajo a la derecha, encima de todo lo que navega pero sin tapar la
/// columna, el aviso de una aprobación nueva.
class _WorkArea extends StatelessWidget {
  const _WorkArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(size: Size(constraints.maxWidth, constraints.maxHeight)),
        child: Stack(
          children: [
            Positioned.fill(child: child),
            const Positioned(right: 16, bottom: 16, child: ApprovalToastHost()),
          ],
        ),
      ),
    );
  }
}

/// La columna y su barra. Tiene su propio Navigator de una sola página: es
/// lo que les da Overlay a los tooltips, menús y diálogos de la columna, que
/// viven fuera del Navigator de la app.
class _DockSide extends StatefulWidget {
  const _DockSide();

  @override
  State<_DockSide> createState() => _DockSideState();
}

class _DockSideState extends State<_DockSide> {
  final _route = PageRouteBuilder<void>(
    pageBuilder: (context, animation, secondary) => const _DockSideContent(),
    transitionDuration: Duration.zero,
  );

  @override
  Widget build(BuildContext context) {
    // Su propio ámbito de héroes: el HeroController de la app no se puede
    // compartir entre dos Navigators (el de la app y el de la columna).
    return HeroControllerScope.none(
      child: Navigator(onGenerateInitialRoutes: (navigator, name) => [_route]),
    );
  }
}

class _DockSideContent extends StatelessWidget {
  const _DockSideContent();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<DockViewModel, DockState>(
      viewmodel: DockService.instance.notifier,
      build: (dock, viewmodel, keepDock) {
        return ReactiveViewModelBuilder<AgentsViewModel, AgentsState>(
          viewmodel: AgentsService.instance.notifier,
          build: (agents, agentsViewModel, keepAgents) {
            return ReactiveViewModelBuilder<WorkspaceViewModel, WorkspaceState>(
              viewmodel: WorkspaceService.instance.notifier,
              build: (workspace, workspaceViewModel, keepWorkspace) {
                return ReactiveViewModelBuilder<
                  ProjectsViewModel,
                  ProjectsState
                >(
                  viewmodel: ProjectsService.instance.notifier,
                  build: (projects, projectsViewModel, keepProjects) {
                    return ReactiveViewModelBuilder<
                      AutomodeViewModel,
                      AutomodeState
                    >(
                      viewmodel: AutomodeService.instance.notifier,
                      build: (automode, automodeViewModel, keepAutomode) =>
                          ReactiveViewModelBuilder<
                            ApprovalsViewModel,
                            ApprovalsState
                          >(
                            viewmodel: ApprovalsService.instance.notifier,
                            build: (approvals, approvalsViewModel, keep) =>
                                Material(
                                  color: AppColors.panel,
                                  child: Row(
                                    crossAxisAlignment: .stretch,
                                    children: [
                                      _DockColumn(
                                        dock: dock,
                                        flow: viewmodel.flowContent,
                                        contextLabel: viewmodel.contextLabel,
                                      ),
                                      DockToolbar(
                                        panel: dock.panel,
                                        unreadKeelAi:
                                            viewmodel.unreadKeelAiReplies,
                                        flowSignal: viewmodel.flowSignal,
                                        waitingTickets:
                                            automodeViewModel.waitingCount,
                                        pendingApprovals:
                                            approvals.pendingCount,
                                      ),
                                    ],
                                  ),
                                ),
                          ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _DockColumn extends StatelessWidget {
  const _DockColumn({
    required this.dock,
    required this.flow,
    required this.contextLabel,
  });

  final DockState dock;
  final FlowContent flow;
  final String? contextLabel;

  @override
  Widget build(BuildContext context) {
    final open = dock.panel != DockPanel.none;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: open ? dock.width : 0,
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: open
            ? const Border(left: BorderSide(color: AppColors.rule))
            : null,
      ),
      clipBehavior: .hardEdge,
      child: OverflowBox(
        alignment: .centerLeft,
        minWidth: dock.width,
        maxWidth: dock.width,
        child: Stack(
          children: [
            Positioned.fill(
              child: switch (dock.panel) {
                DockPanel.keelAi => KeelAiDockView(
                  dock: dock,
                  contextLabel: contextLabel,
                ),
                DockPanel.flow => FlowDockView(content: flow),
                DockPanel.automode => const AutomodeDockView(),
                DockPanel.keel => const ApprovalsDockView(),
                DockPanel.none => const SizedBox.shrink(),
              },
            ),
            const Positioned(left: 0, top: 0, bottom: 0, child: _ResizeGrip()),
          ],
        ),
      ),
    );
  }
}

/// El borde izquierdo de la columna: arrastrarlo cambia el ancho entre 320 y
/// 560 px.
class _ResizeGrip extends StatelessWidget {
  const _ResizeGrip();

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: .translucent,
        onHorizontalDragUpdate: (details) =>
            DockService.instance.notifier.resizeBy(details.delta.dx),
        child: const SizedBox(width: 6),
      ),
    );
  }
}
