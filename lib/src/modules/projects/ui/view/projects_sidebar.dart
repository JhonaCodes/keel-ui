import 'dart:async';

import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/core/ui/inline_rename_field.dart';
import 'package:keel_ui/src/modules/agents/model/agent_icon_colors.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/agent_status_icon.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/use_agent_panel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/boards/viewmodel/boards_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/plan_usage_block.dart';
import 'package:keel_ui/src/modules/memory/ui/screen/project_memory_screen.dart';
import 'package:keel_ui/src/modules/projects/ui/screen/project_form_screen.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/project_delete_dialog.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_plan_list.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/requirements/ui/screen/requirement_form_screen.dart';
import 'package:keel_ui/src/modules/requirements/ui/screen/requirements_screen.dart';
import 'package:keel_ui/src/modules/requirements/ui/widget/requirements_group.dart';
import 'package:keel_ui/src/modules/requirements/viewmodel/requirements_viewmodel.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/projects_sidebar_state.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_session_item.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_band_list.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_heading.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_project_tabs.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_pulse.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_running_now.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_search_field.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_section_list.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_session_row.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/projects_sidebar_viewmodel.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/sidebar_layout_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// La columna de Proyectos: encabezado, búsqueda ⌘K, «En curso», los
/// grupos con sus proyectos y, bajo el abierto, sus pestañas y sesiones; al
/// pie, el uso de los planes.
///
/// No decide nada de navegación: cada fila le pide a [WorkspaceViewModel] que
/// abra algo, y el área central dibuja lo que ese lente diga. Lo que se ve
/// con la búsqueda puesta lo decide [ProjectsSidebarViewModel].
class ProjectsSidebar extends StatelessWidget {
  const ProjectsSidebar({
    super.key,
    required this.state,
    required this.workspace,
    required this.onNewProject,
    required this.onManageProjects,
    required this.onManageAgents,
    required this.onOpenMachine,
  });

  final ProjectsState state;
  final WorkspaceState workspace;
  final VoidCallback onNewProject;
  final VoidCallback onManageProjects;
  final VoidCallback onManageAgents;

  /// Abre Máquina: lo dispara el bloque de uso de planes.
  final VoidCallback onOpenMachine;

  @override
  Widget build(BuildContext context) {
    // Suscripto y no leído del singleton: el catálogo de workflows carga
    // asincrónico, y el avance del Estado depende de él.
    return ReactiveViewModelBuilder<WorkflowsViewModel, WorkflowsState>(
      viewmodel: WorkflowsService.instance.notifier,
      build: (workflowsState, workflows, keepWorkflows) =>
          ReactiveViewModelBuilder<
            ProjectsSidebarViewModel,
            ProjectsSidebarState
          >(
            viewmodel: ProjectsSidebarService.instance.notifier,
            build: (sidebarState, sidebar, keepSidebar) => Container(
              width: SidebarMetrics.width,
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  SidebarSectionDropHead(
                    kind: .project,
                    presentIds: sidebar.projectIdsOf(state.projects),
                    child: _ProjectsHeader(
                      projects: state.projects,
                      onAdd: onNewProject,
                      onManage: onManageProjects,
                    ),
                  ),
                  const SidebarSearchField(),
                  Expanded(
                    child: _ProjectsList(
                      state: state,
                      workspace: workspace,
                      onManageAgents: onManageAgents,
                    ),
                  ),
                  PlanUsageBlock(onOpenMachine: onOpenMachine),
                ],
              ),
            ),
          ),
    );
  }
}

/// «Projects» y sus tres acciones: nuevo grupo, gestionar y nuevo proyecto.
class _ProjectsHeader extends StatelessWidget {
  const _ProjectsHeader({
    required this.projects,
    required this.onAdd,
    required this.onManage,
  });

  final List<Project> projects;
  final VoidCallback onAdd;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              t.sidebarSectionProjects,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: SidebarMetrics.titleSize,
                fontWeight: .w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          _HeaderAction(
            tooltip: t.sidebarTooltipNewGroup,
            icon: Icons.folder_outlined,
            onPressed: () => SidebarLayoutService.instance.notifier.createGroup(
              .project,
              presentIds: ProjectsSidebarService.instance.notifier.projectIdsOf(
                projects,
              ),
            ),
          ),
          _HeaderAction(
            tooltip: t.sidebarTooltipManageProjects,
            icon: Icons.tune,
            onPressed: onManage,
          ),
          _HeaderAction(
            tooltip: t.sidebarTooltipNewProject,
            icon: Icons.add,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

/// Un botón de ícono de 28 puntos, apagado hasta que se le pasa el mouse.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: SidebarMetrics.iconSize),
      color: scheme.onSurfaceVariant,
      hoverColor: scheme.surfaceContainerHigh,
      constraints: const BoxConstraints.tightFor(
        width: SidebarMetrics.iconButton,
        height: SidebarMetrics.iconButton,
      ),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
        ),
      ),
      onPressed: onPressed,
    );
  }
}

/// Lo que scrollea entre la búsqueda y el uso de planes.
class _ProjectsList extends StatelessWidget {
  const _ProjectsList({
    required this.state,
    required this.workspace,
    required this.onManageAgents,
  });

  final ProjectsState state;
  final WorkspaceState workspace;
  final VoidCallback onManageAgents;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sidebar = ProjectsSidebarService.instance.notifier;
    final navigator = WorkspaceService.instance.notifier;
    final projects = state.projects;
    final openProjectId = sidebar.openProjectIdOf(workspace, state);

    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
      children: [
        SidebarRunningNow(
          sessions: sidebar.runningSessions(projects),
          onOpen: navigator.openSession,
        ),
        const _GroupsHeading(),
        if (projects.isEmpty) _ListHint(label: t.emptyProjectsHint),
        if (sidebar.hasNoMatches(projects))
          _ListHint(label: t.sidebarSearchNoMatches),
        SidebarBandList<Project>(
          kind: .project,
          items: projects,
          idOf: (project) => project.id,
          labelOf: (project) => project.name,
          visibleIds: sidebar.visibleProjectIds(projects),
          runningSessions: sidebar.runningSessionsById(projects),
          searching: sidebar.isSearching,
          selectedId: openProjectId,
          rowBuilder: (project) => _ProjectRow(
            project: project,
            isOpen: project.id == openProjectId,
            presentIds: sidebar.projectIdsOf(projects),
          ),
          belowBuilder: (project) => project.id == openProjectId
              ? _OpenProjectParts(project: project, workspace: workspace)
              : const SizedBox.shrink(),
        ),
        RequirementsGroup(
          selectedProjectId: state.selectedProjectId,
          selectedRequirementId: workspace.lens == .requirement
              ? RequirementsService.instance.notifier.data.selectedId
              : null,
          onSelect: navigator.openRequirement,
          onManage: () =>
              showFormPanel(context, child: const RequirementsScreen()),
          onAdd: () => openRequirementFormPanel(context),
        ),
        _LooseAgents(workspace: workspace, onManage: onManageAgents),
      ],
    );
  }
}

/// «Groups», solo cuando hay alguno: sin grupos, el título no ordena nada.
class _GroupsHeading extends StatelessWidget {
  const _GroupsHeading();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SidebarLayoutViewModel, SidebarLayoutState>(
      viewmodel: SidebarLayoutService.instance.notifier,
      build: (state, layout, keep) => layout.hasGroups(.project)
          ? SidebarHeading(label: AppLocalizations.of(context).sidebarGroups)
          : const SizedBox.shrink(),
    );
  }
}

/// Una línea de ayuda apagada dentro de la lista.
class _ListHint extends StatelessWidget {
  const _ListHint({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: SidebarMetrics.sectionSize,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Lo que cuelga del proyecto abierto: Estado / Tableros / Sesiones como
/// pestañas, sus sesiones y «+ Nueva sesión».
///
/// No se arrastra con el proyecto: son sus partes, no ítems de la lista.
class _OpenProjectParts extends StatelessWidget {
  const _OpenProjectParts({required this.project, required this.workspace});

  final Project project;
  final WorkspaceState workspace;

  @override
  Widget build(BuildContext context) {
    final sidebar = ProjectsSidebarService.instance.notifier;
    final navigator = WorkspaceService.instance.notifier;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        // Suscripto a los tableros: su conteo aparece cuando cargan.
        ReactiveViewModelBuilder<BoardsViewModel, BoardsState>(
          viewmodel: BoardsService.instance.notifier,
          build: (boardsState, boards, keep) => SidebarProjectTabs(
            view: sidebar.tabsOf(project, workspace.lens),
            onStatus: () => navigator.openProjectState(project.id),
            onBoards: () => navigator.openBoards(project.id),
            onSessions: () => sidebar.openSessionsTab(project),
          ),
        ),
        ...sidebar
            .sessionItemsOf(project, workspace.lens)
            .map((item) => _SessionEntry(project: project, item: item)),
        _NewSessionRow(onTap: () => navigator.openNewSession(project.id)),
      ],
    );
  }
}

/// Una sesión con su plan desplegado debajo cuando es la activa.
class _SessionEntry extends StatelessWidget {
  const _SessionEntry({required this.project, required this.item});

  final Project project;
  final SidebarSessionItem item;

  Future<void> _confirmAndClose(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.labelCloseSession,
      body: t.messageCloseSessionBody(item.session.title),
      confirmLabel: t.labelCloseSession,
      destructive: true,
    );
    if (confirmed) {
      ProjectsService.instance.notifier.closeSession(
        project.id,
        item.session.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sidebar = ProjectsSidebarService.instance.notifier;
    final sessionId = item.session.id;
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SidebarSessionRow(
          item: item,
          openEmptyWhen: kDefaultSessionTitle,
          onTap: () => WorkspaceService.instance.notifier.openSession(
            project.id,
            sessionId,
          ),
          onRename: (name) =>
              sidebar.renameSession(project.id, sessionId, name),
          onClose: () => _confirmAndClose(context),
        ),
        if (item.showsPlan) _NestedPlan(project: project, item: item),
      ],
    );
  }
}

/// «+ New session», en dorado, a la altura de las sesiones.
class _NewSessionRow extends StatelessWidget {
  const _NewSessionRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      hoverColor: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SidebarMetrics.sessionIndent,
          5,
          8,
          5,
        ),
        child: Text(
          AppLocalizations.of(context).sidebarAddSession,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: SidebarMetrics.rowSize,
            color: scheme.primary,
          ),
        ),
      ),
    );
  }
}

/// La fila de un proyecto: «# nombre» y, si algo corre adentro, el punto
/// que late con cuántas sesiones.
///
/// Un clic lo abre o lo cierra, el doble clic lo renombra ahí mismo y el
/// botón derecho abre su menú: abrir o cerrar, renombrar, editar, mover entre
/// grupos y eliminar.
class _ProjectRow extends StatefulWidget {
  const _ProjectRow({
    required this.project,
    required this.isOpen,
    required this.presentIds,
  });

  final Project project;
  final bool isOpen;

  /// Los proyectos que existen: la disposición los necesita para mover.
  final List<String> presentIds;

  @override
  State<_ProjectRow> createState() => _ProjectRowState();
}

class _ProjectRowState extends State<_ProjectRow> {
  final _rename = InlineRenameHandle();
  bool _hovering = false;

  Project get project => widget.project;

  @override
  void dispose() {
    _rename.dispose();
    super.dispose();
  }

  void _toggle() => ProjectsSidebarService.instance.notifier.toggleProject(
    project.id,
    isOpen: widget.isOpen,
  );

  /// El menú del clic derecho. Sale donde apuntaste.
  Future<void> _openMenu(Offset position) async {
    final overlay = Overlay.of(context).context.findRenderObject();
    if (overlay is! RenderBox) return;
    final t = AppLocalizations.of(context);
    final layout = SidebarLayoutService.instance.notifier;
    const kind = SidebarSectionKind.project;
    final current = layout.groupOf(kind, project.id);
    final locked = CatalogLocksService.instance.notifier.isLocked(
      CatalogLockKind.project,
      project.name,
    );

    final choice = await showMenu<_ProjectAction>(
      context: context,
      position: RelativeRect.fromRect(
        position & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          value: const _ProjectAction(.toggle),
          child: Text(widget.isOpen ? t.sidebarMenuClose : t.sidebarMenuOpen),
        ),
        PopupMenuItem(
          value: const _ProjectAction(.rename),
          child: Text(t.sidebarMenuRename),
        ),
        PopupMenuItem(
          value: const _ProjectAction(.edit),
          enabled: !locked,
          child: Text(t.sidebarMenuEdit),
        ),
        PopupMenuItem(
          value: const _ProjectAction(.memory),
          child: Text(t.sidebarMenuMemory),
        ),
        const PopupMenuDivider(),
        ...layout
            .groupsOf(kind)
            .where((group) => group.id != current?.id)
            .map(
              (group) => PopupMenuItem(
                value: _ProjectAction(.moveTo, group.id),
                child: Text(t.sidebarMenuMoveTo(group.name)),
              ),
            ),
        PopupMenuItem(
          value: const _ProjectAction(.newGroup),
          child: Text(t.sidebarMenuNewGroupWith),
        ),
        if (current case final group?)
          PopupMenuItem(
            value: const _ProjectAction(.ungroup),
            child: Text(t.sidebarMenuUngroupFrom(group.name)),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: const _ProjectAction(.delete),
          enabled: !locked,
          child: Text(
            locked ? t.sidebarMenuDeleteLocked : t.sidebarMenuDelete,
            style: TextStyle(
              color: locked ? null : Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    );
    if (!mounted || choice == null) return;

    switch (choice.verb) {
      case .toggle:
        _toggle();
      case .rename:
        _rename.start();
      case .edit:
        await openProjectFormScreen(context, initial: project);
      case .memory:
        await openProjectMemoryScreen(context, project);
      case .moveTo:
        if (choice.groupId case final groupId?) {
          await layout.moveToGroup(
            kind,
            project.id,
            groupId,
            presentIds: widget.presentIds,
          );
        }
      case .newGroup:
        await layout.createGroup(
          kind,
          presentIds: widget.presentIds,
          itemId: project.id,
        );
      case .ungroup:
        await layout.moveToRoot(
          kind,
          project.id,
          presentIds: widget.presentIds,
        );
      case .delete:
        if (mounted) await confirmAndDeleteProject(context, project);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final sidebar = ProjectsSidebarService.instance.notifier;
    final isLit = widget.isOpen || _hovering;

    return Material(
      color: widget.isOpen ? scheme.surfaceContainerHigh : Colors.transparent,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: InkWell(
        onTap: _toggle,
        onDoubleTap: _rename.start,
        onSecondaryTapDown: (details) => _openMenu(details.globalPosition),
        onHover: (hovering) => setState(() => _hovering = hovering),
        hoverColor: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            children: [
              Text(
                SidebarGlyphs.channel,
                style: TextStyle(
                  fontSize: SidebarMetrics.projectSize,
                  color: widget.isOpen ? scheme.primary : scheme.outline,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: InlineRenameField(
                  value: project.name,
                  handle: _rename,
                  hintText: t.sidebarHintProjectName,
                  validate: validateProjectName,
                  onRename: (name) => ProjectsService.instance.notifier
                      .renameProject(project.id, name),
                  style: TextStyle(
                    fontSize: SidebarMetrics.projectSize,
                    color: isLit ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              // La marca de que este proyecto no es tuyo para decidir: va en
              // la lista porque cambia lo que podés pedirle antes de abrirlo.
              if (!project.maintained) ...[
                const SizedBox(width: 4),
                Tooltip(
                  message: t.sidebarTooltipReadOnlyProject,
                  child: Icon(
                    Icons.lock_outline,
                    size: 12,
                    color: scheme.outline,
                  ),
                ),
              ],
              if (sidebar.isProjectRunning(project)) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: t.sidebarTooltipSessionsWorking(
                    sidebar.runningSessionsIn(project),
                  ),
                  child: SidebarRunningCount(
                    label: t.sidebarCount(sidebar.runningSessionsIn(project)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Los agentes sueltos: su título con las dos aberturas —usar uno
/// registrado como chat 1:1, o ir al registro— y la lista.
class _LooseAgents extends StatelessWidget {
  const _LooseAgents({required this.workspace, required this.onManage});

  final WorkspaceState workspace;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final navigator = WorkspaceService.instance.notifier;
    return ReactiveViewModelBuilder<AgentsViewModel, AgentsState>(
      viewmodel: AgentsService.instance.notifier,
      build: (agentsState, viewmodel, keep) {
        // Sin las sesiones de Keel AI: el asistente vive en su columna, no
        // acá entre los agentes que registró el usuario.
        final agents = viewmodel.listableAgents;
        final sidebar = ProjectsSidebarService.instance.notifier;
        final selectedAgentId = sidebar.openAgentIdOf(
          workspace,
          agentsState.selectedAgentId,
        );
        return Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            SidebarSectionDropHead(
              kind: .agent,
              presentIds: sidebar.agentIdsOf(agents),
              child: _LooseAgentsHead(
                onAdd: () => openUseAgentPanel(context),
                onManage: onManage,
              ),
            ),
            if (agents.isEmpty)
              _ListHint(label: t.emptyAgentsHint)
            else
              SidebarSectionList<Agent>(
                kind: .agent,
                items: agents,
                idOf: (agent) => agent.id,
                labelOf: (agent) => agent.name,
                selectedId: selectedAgentId,
                runningIds: sidebar.runningAgentIdsOf(agents),
                rowBuilder: (agent) => _LooseAgentRow(
                  agent: agent,
                  selected: agent.id == selectedAgentId,
                  onTap: () => navigator.openAgent(agent.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// «Loose agents» con sus dos acciones, escrito como los demás títulos.
class _LooseAgentsHead extends StatelessWidget {
  const _LooseAgentsHead({required this.onAdd, required this.onManage});

  final VoidCallback onAdd;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Expanded(child: SidebarHeading(label: t.sidebarLooseAgents)),
          _HeaderAction(
            tooltip: t.sidebarTooltipManageAgents,
            icon: Icons.tune,
            onPressed: onManage,
          ),
          _HeaderAction(
            tooltip: t.sidebarTooltipUseAgent,
            icon: Icons.add,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

/// Un chat 1:1 con un agente registrado, fuera de todo proyecto.
class _LooseAgentRow extends StatelessWidget {
  const _LooseAgentRow({
    required this.agent,
    required this.selected,
    required this.onTap,
  });

  final Agent agent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.surfaceContainerHigh : Colors.transparent,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: InkWell(
        onTap: onTap,
        hoverColor: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            children: [
              AgentStatusIcon(
                color: agent.iconColor,
                selected: selected,
                isWorking: agent.isStreaming,
                contextRatio: agent.contextUsageRatio,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  agent.name,
                  overflow: .ellipsis,
                  style: TextStyle(
                    fontSize: SidebarMetrics.projectSize,
                    color: selected
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ProjectVerb {
  toggle,
  rename,
  edit,
  memory,
  moveTo,
  newGroup,
  ungroup,
  delete,
}

/// Lo que se eligió en el menú de un proyecto; [groupId] solo para mover.
class _ProjectAction {
  const _ProjectAction(this.verb, [this.groupId]);

  final _ProjectVerb verb;
  final String? groupId;

  @override
  bool operator ==(Object other) =>
      other is _ProjectAction && other.verb == verb && other.groupId == groupId;

  @override
  int get hashCode => Object.hash(verb, groupId);
}

/// El plan de una sesión, colgado de ella: sangrado y con una guía vertical
/// a la izquierda, para que sus tickets (HP-08, HP-14) se lean como parte
/// de esa sesión y no como sesiones hermanas.
class _NestedPlan extends StatelessWidget {
  const _NestedPlan({required this.project, required this.item});

  final Project project;
  final SidebarSessionItem item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 22, bottom: 6),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.rule, width: 1.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: SessionPlanList(project: project, session: item.session),
      ),
    ),
  );
}
