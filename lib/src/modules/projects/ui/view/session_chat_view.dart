import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:desktop_drop/desktop_drop.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_ui/src/integrations/workspace_roots/workspace_roots.dart';
import 'package:keel_ui/src/integrations/gpt_mcp_node/gpt_mcp_node.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_core/modules/agents/service/chat_attachment_store.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_attachment_strip.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_column.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/permission_request_banner.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/plan_mode_toggle.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/plan_ready_banner.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_queued_message.dart';
import 'package:keel_core/modules/projects/model/session_tab.dart';
import 'package:keel_ui/src/modules/projects/ui/view/session_e2e_view.dart';
import 'package:keel_core/integrations/chat_references/chat_references.dart';
import 'package:keel_ui/src/modules/projects/ui/view/session_map_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_decision_card.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_agent_picker.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_live_turn_strip.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_crew_bar.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_report_tabs.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_thread_tabs.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_timeline_list.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/thread_timeline_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/queued_message_editor_dialog.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/queued_messages_panel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';
import 'package:keel_core/modules/projects/model/resolution_finding.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/pr_review_notice_bar.dart';
import 'package:keel_ui/src/modules/workflows/ui/screen/workflow_picker_panel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';
import 'package:keel_e2e_panel/keel_e2e_panel.dart'
    show
        HostFailed,
        KeelE2eHostService,
        KeelE2eHostState,
        KeelE2eHostViewModel,
        LiveRunService;

/// The channel: one shared thread where every member of the project writes,
/// with the running workflow beside it.
///
/// Stateless: which tab is open lives in [ProjectsViewModel], keyed by
/// project — not in a local `setState` — so the view model can jump to E2E
/// by itself on a step transition (architecture §14).
class SessionChatView extends StatelessWidget {
  const SessionChatView({super.key, required this.project});

  final Project project;

  /// Subscribes to the three catalogues the channel depends on. Reading them
  /// straight off their singletons instead — which is what this used to do —
  /// means the channel renders before they finish loading and never rebuilds:
  /// no author names, no colours, no step chips, and a panel claiming the
  /// project has no workflow.
  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<AgentProfilesViewModel, AgentProfilesState>(
      viewmodel: AgentProfilesService.instance.notifier,
      build: (profilesState, profilesViewModel, keepProfiles) {
        return ReactiveViewModelBuilder<WorkflowsViewModel, WorkflowsState>(
          viewmodel: WorkflowsService.instance.notifier,
          build: (workflowsState, workflowsViewModel, keepWorkflows) {
            return ReactiveViewModelBuilder<ProjectsViewModel, ProjectsState>(
              viewmodel: ProjectsService.instance.notifier,
              build: (projectsState, projects, keepProjects) {
                // El de la SESIÓN abierta, no el del proyecto: dos sesiones
                // del mismo proyecto pueden correr flujos distintos, y el
                // panel de la derecha tiene que mostrar el que está
                // corriendo acá.
                final workflow = switch (project.activeSession) {
                  final Session open => projects.workflowOf(open),
                  _ => projects.defaultWorkflowOf(project),
                };
                return _ProjectChannel(
                  project: project,
                  members: projects.membersOf(
                    project,
                    session: project.activeSession,
                  ),
                  allProfiles: profilesState.profiles,
                  workflow: workflow,
                  projectTab: projects
                      .tabOf(project.id)
                      .effective(SessionTab.available),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ProjectChannel extends StatelessWidget {
  const _ProjectChannel({
    required this.project,
    required this.members,
    required this.allProfiles,
    required this.workflow,
    required this.projectTab,
  });

  final Project project;
  final List<AgentProfile> members;
  final List<AgentProfile> allProfiles;
  final Workflow? workflow;

  /// Canal, mapa o E2E: lo decide el proyecto (el flujo salta solo a E2E).
  final SessionTab projectTab;

  @override
  Widget build(BuildContext context) {
    final session = project.activeSession;
    return ReactiveViewModelBuilder<SessionThreadViewModel, SessionThreadState>(
      viewmodel: SessionThreadService.instance.notifier,
      build: (state, threads, keep) => _ChannelLayout(
        project: project,
        members: members,
        workflow: workflow,
        projectTab: projectTab,
        tab: threads.tabOf(session?.id ?? '', projectTab),
        view: switch (session) {
          final Session open => threads.timelineViewOf(
            session: open,
            workflow: workflow,
            members: members,
            allProfiles: allProfiles,
          ),
          null => null,
        },
      ),
    );
  }
}

class _ChannelLayout extends StatelessWidget {
  const _ChannelLayout({
    required this.project,
    required this.members,
    required this.workflow,
    required this.projectTab,
    required this.tab,
    required this.view,
  });

  final Project project;
  final List<AgentProfile> members;
  final Workflow? workflow;
  final SessionTab projectTab;
  final SessionThreadTab tab;
  final SessionTimelineView? view;

  @override
  Widget build(BuildContext context) {
    final session = project.activeSession;
    final channel = SessionThreadService.instance.notifier.channelOf(
      session,
      members,
      unknownAuthor: 'agente',
    );
    final chat = projectTab == SessionTab.chat;

    return Column(
      children: [
        _ChannelHeader(
          project: project,
          session: session,
          workflow: workflow,
          tab: tab,
          view: view,
        ),
        if (project.workingDirectory.trim().isEmpty)
          _MissingFolderBanner(projectId: project.id),
        Expanded(
          child: _ChannelBody(
            project: project,
            members: members,
            workflow: workflow,
            tab: tab,
            view: view,
          ),
        ),
        if (channel.liveTurn case final turn? when chat)
          ChatColumnBox(child: SessionLiveTurnStrip(turn: turn)),
        // Lo que un agente te pidió y sin lo cual su nodo no sigue. Va antes
        // que el permiso post-hoc y que el plan: es un turno suspendido
        // esperándote de verdad.
        if ((session, channel.decision) case (
          final Session open,
          final decision?,
        ) when chat)
          SessionDecisionCard(
            key: ValueKey(decision.id),
            decision: decision,
            memberHandle: channel.decisionHandle ?? '',
            memberBadge: channel.decisionBadge,
            onAnswer: (answer) =>
                ProjectsService.instance.notifier.answerSessionDecision(
                  project.id,
                  open.id,
                  decision.id,
                  answer: answer,
                ),
            onApprove: () =>
                ProjectsService.instance.notifier.answerSessionDecision(
                  project.id,
                  open.id,
                  decision.id,
                  approve: true,
                ),
            onReject: () =>
                ProjectsService.instance.notifier.answerSessionDecision(
                  project.id,
                  open.id,
                  decision.id,
                  approve: false,
                ),
            onPermission: (grant, scope) =>
                ProjectsService.instance.notifier.answerSessionDecision(
                  project.id,
                  open.id,
                  decision.id,
                  approve: grant,
                  scope: scope,
                ),
          ),
        if ((session, channel.permission) case (
          final Session open,
          final request?,
        ) when chat)
          PermissionRequestBanner(
            request: request,
            onRespond: (grant) => ProjectsService.instance.notifier
                .respondToSessionPermission(project.id, open.id, grant: grant),
            onDismiss: () => ProjectsService.instance.notifier
                .dismissSessionPermission(project.id, open.id),
          ),
        // Una tarjeta a la vez: el permiso es un turno suspendido
        // esperándote, así que le gana a la decisión sobre un plan.
        if (chat && session != null && channel.showPlanBanner)
          PlanReadyBanner(
            onImplement: () => ProjectsService.instance.notifier
                .implementSessionPlan(project.id, session.id),
            onKeepPlanning: () => ProjectsService.instance.notifier
                .keepPlanningSession(project.id, session.id),
          ),
        // A finding remains visible at the point where the user can provide
        // a decision or missing context to the case owner.
        if (channel.finding case final finding? when chat)
          _FindingBar(finding: finding),
        // Review comments Keel sent to this session from its pull request.
        if (chat && session != null) PrReviewNoticeBar(sessionId: session.id),
        // Sin barra de progreso sobre el compositor: que el flujo corre lo
        // dice la línea en vivo del turno, arriba.
        if (chat)
          _Composer(project: project, session: session, members: members),
      ],
    );
  }
}

/// Lo que muestra la pestaña abierta: la línea de tiempo, los cambios, las
/// herramientas o el uso de la sesión, el mapa o el panel de E2E.
class _ChannelBody extends StatelessWidget {
  const _ChannelBody({
    required this.project,
    required this.members,
    required this.workflow,
    required this.tab,
    required this.view,
  });

  final Project project;
  final List<AgentProfile> members;
  final Workflow? workflow;
  final SessionThreadTab tab;
  final SessionTimelineView? view;

  @override
  Widget build(BuildContext context) {
    final session = project.activeSession;
    return switch ((tab, session, view)) {
      (SessionThreadTab.map, _, _) => SessionMapView(
        project: project,
        session: session,
        members: members,
        workflow: workflow,
      ),
      (SessionThreadTab.e2e, _, _) => SessionE2eView(
        project: project,
        session: session,
      ),
      (
        SessionThreadTab.thread,
        final Session open,
        final SessionTimelineView view,
      ) =>
        SessionTimelineList(
          projectId: project.id,
          sessionId: open.id,
          rows: view.rows,
          focusedStepKey: SessionThreadService.instance.notifier.data
              .focusedStepOf(open.id),
          closing: SessionThreadService.instance.notifier.closingOf(
            project: project,
            session: open,
            workflow: workflow,
            members: members,
            view: view,
          ),
          references: CodeReferenceContext(
            workingDirectory: project.workingDirectory,
            repoLabel: project.name,
            changes: view.timeline.fileChanges,
          ),
        ),
      (SessionThreadTab.changes, _, final SessionTimelineView view) =>
        SessionChangesTab(projectId: project.id, view: view),
      (SessionThreadTab.tools, _, final SessionTimelineView view) =>
        SessionToolsTab(view: view),
      (
        SessionThreadTab.usage,
        final Session open,
        final SessionTimelineView view,
      ) =>
        SessionUsageTab(
          view: view,
          coverage: open.resolutionCase?.coverage ?? const [],
        ),
      (
        SessionThreadTab.thread ||
            SessionThreadTab.changes ||
            SessionThreadTab.tools ||
            SessionThreadTab.usage,
        _,
        _,
      ) =>
        _EmptyChannel(projectId: project.id),
    };
  }
}

/// Los filtros del hilo que no son un agente: por paso, notas del sistema,
/// subagentes, y volver a verlo todo.
class _ThreadFilterMenu extends StatelessWidget {
  const _ThreadFilterMenu({
    required this.sessionId,
    required this.view,
    required this.hasSubagents,
  });

  final String sessionId;
  final SessionTimelineView view;
  final bool hasSubagents;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final threads = SessionThreadService.instance.notifier;
    final filter = view.filter;

    return MenuAnchor(
      menuChildren: [
        ...view.filterNodes.map(
          (node) => CheckboxMenuButton(
            value: filter.nodeIds.contains(node.id),
            onChanged: (_) => threads.toggleNode(sessionId, node.id),
            child: Text(node.title),
          ),
        ),
        CheckboxMenuButton(
          value: filter.showSystem,
          onChanged: (selected) =>
              threads.setShowSystem(sessionId, selected ?? false),
          child: Text(t.chatFilterSystem),
        ),
        if (hasSubagents)
          CheckboxMenuButton(
            value: filter.showSubagents,
            onChanged: (selected) =>
                threads.setShowSubagents(sessionId, selected ?? false),
            child: Text(t.chatFilterSubagents),
          ),
        if (!filter.isDefault)
          MenuItemButton(
            onPressed: () => threads.resetFilter(sessionId),
            child: Text(t.chatFilterAll),
          ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: t.chatFilterThread,
        visualDensity: .compact,
        iconSize: 16,
        color: filter.isDefault ? AppColors.inkSoft : AppColors.brass,
        icon: const Icon(Icons.tune),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({
    required this.project,
    required this.session,
    required this.members,
  });

  final Project project;
  final Session? session;
  final List<AgentProfile> members;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _controller = TextEditingController();
  final List<String> _attachments = [];
  bool _isDragging = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ProjectReferenceScope get _referenceScope =>
      ProjectReferenceScope(project: widget.project, members: widget.members);

  Future<List<ChatReferenceSuggestion>> _suggestions(
    ChatReferenceQuery query,
  ) async {
    final local = await ChatReferenceService.suggestions(
      scope: _referenceScope,
      query: query,
    );
    if (query.kind != ChatReferenceKind.directory || !mounted) return local;
    final term = query.text.toLowerCase();
    return [
      ...local,
      for (final other in ProjectsService.instance.notifier.data.projects)
        if (other.id != widget.project.id &&
            other.workingDirectory.trim().isNotEmpty &&
            other.name.toLowerCase().contains(term))
          ChatReferenceSuggestion(
            kind: ChatReferenceKind.directory,
            title: other.workingDirectory,
            subtitle: other.name,
            insertion: other.workingDirectory,
            searchText: other.name,
          ),
    ];
  }

  void _send() {
    final text = _controller.text;
    if (text.trim().isEmpty && _attachments.isEmpty) return;
    final session = widget.session;
    if (session == null) return;
    final images = [..._attachments];
    if (session.isRunning) {
      unawaited(
        ProjectsService.instance.notifier.queueSessionMessage(
          widget.project.id,
          session.id,
          text,
          imagePaths: images,
        ),
      );
    } else {
      unawaited(
        ProjectsService.instance.notifier.sendToChannel(
          widget.project.id,
          text,
          imagePaths: images,
        ),
      );
    }
    _controller.clear();
    setState(_attachments.clear);
  }

  Future<void> _editQueuedMessage(SessionQueuedMessage message) async {
    final edited = await showDialog<String>(
      context: context,
      builder: (_) => QueuedMessageEditorDialog(message: message),
    );
    final session = widget.session;
    if (edited == null || session == null) return;
    await ProjectsService.instance.notifier.editQueuedSessionMessage(
      widget.project.id,
      session.id,
      message.id,
      edited,
    );
  }

  Future<void> _deleteQueuedMessage(SessionQueuedMessage message) async {
    final session = widget.session;
    if (session == null) return;
    await ProjectsService.instance.notifier.removeQueuedSessionMessage(
      widget.project.id,
      session.id,
      message.id,
    );
    for (final imagePath in message.imagePaths) {
      await ChatAttachmentStore.discard(imagePath);
    }
  }

  Future<void> _sendQueuedNow(SessionQueuedMessage message) async {
    final session = widget.session;
    if (session == null) return;
    await ProjectsService.instance.notifier.sendQueuedSessionMessageNow(
      widget.project.id,
      session.id,
      message.id,
    );
  }

  Future<void> _sendQueuedAfterTurn(SessionQueuedMessage message) async {
    final session = widget.session;
    if (session == null) return;
    await ProjectsService.instance.notifier.sendQueuedSessionMessageAfterTurn(
      widget.project.id,
      session.id,
      message.id,
    );
  }

  Future<void> _holdQueuedMessage(SessionQueuedMessage message) async {
    final session = widget.session;
    if (session == null) return;
    await ProjectsService.instance.notifier.holdQueuedSessionMessage(
      widget.project.id,
      session.id,
      message.id,
    );
  }

  Future<void> _pickImages() async {
    final t = AppLocalizations.of(context);
    final files = await openFiles(
      acceptedTypeGroups: [
        XTypeGroup(
          label: t.fileTypeImages,
          extensions: ChatAttachmentStore.supportedExtensions.toList(),
        ),
      ],
    );
    await _attach([for (final file in files) file.path]);
  }

  Future<void> _attach(List<String> paths) async {
    final stored = await ChatAttachmentStore.adoptImages(paths);
    if (!mounted || stored.isEmpty) return;
    setState(() => _attachments.addAll(stored));
  }

  void _removeAttachment(String path) {
    setState(() => _attachments.remove(path));
    ChatAttachmentStore.discard(path);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final project = widget.project;
    final session = widget.session;
    final composer = SessionThreadService.instance.notifier.composerOf(session);

    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: (details) async {
        setState(() => _isDragging = false);
        await _attach([for (final file in details.files) file.path]);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ChatColumn.sidePadding,
          10,
          ChatColumn.sidePadding,
          14,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ChatColumn.maxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QueuedMessagesPanel(
                  messages: session?.queuedMessages ?? const [],
                  isRunning: composer.running,
                  onEdit: (message) => unawaited(_editQueuedMessage(message)),
                  onDelete: (message) =>
                      unawaited(_deleteQueuedMessage(message)),
                  onSendNow: (message) => unawaited(_sendQueuedNow(message)),
                  onSendAfterTurn: (message) =>
                      unawaited(_sendQueuedAfterTurn(message)),
                  onHold: (message) => unawaited(_holdQueuedMessage(message)),
                ),
                ChatAttachmentStrip(
                  paths: _attachments,
                  onRemove: _removeAttachment,
                ),
                // Mientras se arrastra una imagen, la píldora se marca en
                // dorado: soltarla acá la adjunta.
                DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _isDragging ? AppColors.brass : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ChatComposerBox(
                    controller: _controller,
                    scope: _referenceScope,
                    suggestionsResolver: _suggestions,
                    onSend: _send,
                    enabled: session != null,
                    hintText: switch (composer.placeholder) {
                      SessionComposerPlaceholder.createSession =>
                        t.chatCreateSession,
                      SessionComposerPlaceholder.askForPlan => t.chatAskForPlan,
                      SessionComposerPlaceholder.firstPrompt =>
                        t.chatSessionPrompt(project.name),
                      SessionComposerPlaceholder.message =>
                        t.chatSessionPlaceholder(project.name),
                    },
                    onAttach: _pickImages,
                    triggers: ChatComposerTrigger.values,
                    tools: [
                      if (session != null)
                        PlanModeToggle(
                          enabled: session.planMode,
                          // La sesión corre con el motor de cada miembro,
                          // así que acá no hay un proveedor único: se
                          // explica el caso general y no se promete el modo
                          // nativo de Claude.
                          provider: AgentProvider.codex,
                          onChanged: (enabled) => ProjectsService
                              .instance
                              .notifier
                              .setSessionPlanMode(
                                project.id,
                                session.id,
                                enabled,
                              ),
                        ),
                    ],
                    trailing: [
                      if (session != null && composer.running)
                        ChatStopButton(
                          tooltip: t.chatStop,
                          onPressed: () => ProjectsService.instance.notifier
                              .stopSession(project.id, session.id),
                        ),
                      // El compositor de la sesión cambia el rumbo del flujo:
                      // envía en dorado. Con el flujo corriendo, lo escrito
                      // queda en cola para el paso activo.
                      ChatSendButton(
                        tone: ChatSendTone.primary,
                        tooltip: composer.running ? t.chatQueue : t.chatSend,
                        onPressed: session == null ? null : _send,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    switch (composer.hint) {
                      SessionComposerHint.createdByButton =>
                        t.chatSessionsCreatedByButton,
                      SessionComposerHint.preflight => t.chatRunsPreflight,
                      SessionComposerHint.activeStep => t.chatSessionHint,
                    },
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El encabezado de la sesión: «# proyecto · título» con «workflow X · paso
/// N de M · duración» debajo y, a la derecha, el contexto usado, el PR y el
/// workflow mientras se puede elegir; debajo el equipo (que acota el hilo)
/// y las pestañas Hilo · Cambios · Herramientas · Uso · Mapa · E2E.
class _ChannelHeader extends StatelessWidget {
  const _ChannelHeader({
    required this.project,
    required this.session,
    required this.workflow,
    required this.tab,
    required this.view,
  });

  final Project project;
  final Session? session;
  final Workflow? workflow;
  final SessionThreadTab tab;
  final SessionTimelineView? view;

  @override
  Widget build(BuildContext context) {
    final open = session;
    final threads = SessionThreadService.instance.notifier;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        spacing: 10,
        children: [
          _HeaderTitleRow(
            project: project,
            session: open,
            workflow: workflow,
            view: view,
          ),
          if ((open, view) case (
            final Session open,
            final SessionTimelineView view,
          ))
            SessionCrewBar(
              crew: view.crew,
              onToggle: (profileId) => threads.toggleAuthor(open.id, profileId),
              trailing: [
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => SessionChatGptDialog(
                      projectId: project.id,
                      session: open,
                    ),
                  ),
                  child: const Text('ChatGPT'),
                ),
                _ThreadFilterMenu(
                  sessionId: open.id,
                  view: view,
                  hasSubagents: open.subagents.isNotEmpty,
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).labelSessionAgents,
                  visualDensity: .compact,
                  iconSize: 16,
                  color: AppColors.inkSoft,
                  icon: const Icon(Icons.person_add_alt_outlined),
                  onPressed: () => openSessionAgentPicker(
                    context,
                    projectId: project.id,
                    sessionId: open.id,
                  ),
                ),
              ],
            ),
          SessionThreadTabs(
            tab: tab,
            view: view,
            e2eStatus: const _E2eStatusDot(),
            onSelected: (next) =>
                threads.selectTab(project.id, open?.id ?? '', next),
          ),
        ],
      ),
    );
  }
}

class _HeaderTitleRow extends StatelessWidget {
  const _HeaderTitleRow({
    required this.project,
    required this.session,
    required this.workflow,
    required this.view,
  });

  final Project project;
  final Session? session;
  final Workflow? workflow;
  final SessionTimelineView? view;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final open = session;
    final header = SessionThreadService.instance.notifier.headerOf(
      project,
      open,
    );
    final meta = view?.toMetaLine(t) ?? '';

    return Row(
      spacing: 10,
      children: [
        Expanded(
          flex: 3,
          child: _TitleAndMeta(project: project, header: header, meta: meta),
        ),
        // Todo lo de la derecha, junto y encogible: en un panel angosto el
        // grupo entero se achica en vez de salirse.
        Flexible(
          child: FittedBox(
            fit: .scaleDown,
            alignment: .centerRight,
            child: Row(
              mainAxisSize: .min,
              spacing: 8,
              children: [
                if (header.contextPercent case final percent?)
                  Tooltip(
                    message: switch ((
                      header.contextUsed,
                      header.contextTotal,
                    )) {
                      (final String used, final String total) =>
                        t.threadContextTooltip(used, total),
                      _ => '',
                    },
                    child: _HeaderPill(label: t.labelContextUsage(percent)),
                  ),
                if (header.pullRequest case final pr?) _PullRequestChip(pr: pr),
                if (open != null)
                  _WorkflowChip(
                    project: project,
                    session: open,
                    workflow: workflow,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// «# proyecto · título» en una línea y, debajo, más tenue, «workflow X ·
/// paso N de M · duración» en la suya. Al lado del título la línea de estado
/// se cortaba («paso…») apenas el título era largo; cada una en su renglón,
/// las dos se leen enteras al ancho normal.
class _TitleAndMeta extends StatelessWidget {
  const _TitleAndMeta({
    required this.project,
    required this.header,
    required this.meta,
  });

  final Project project;
  final SessionHeaderView header;
  final String meta;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    mainAxisSize: .min,
    spacing: 2,
    children: [
      Text.rich(
        TextSpan(
          children: [
            const TextSpan(
              text: '# ',
              style: TextStyle(color: AppColors.brass),
            ),
            TextSpan(text: project.name),
            const TextSpan(
              text: ' · ',
              style: TextStyle(color: AppColors.inkFaint),
            ),
            TextSpan(
              text:
                  header.subtitle ??
                  AppLocalizations.of(context).labelNoOpenSession,
            ),
          ],
        ),
        maxLines: 1,
        overflow: .ellipsis,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: .w600,
          color: AppColors.ink,
        ),
      ),
      if (meta.isNotEmpty)
        Text(
          meta,
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
        ),
    ],
  );
}

/// Una píldora del encabezado: borde fino, texto chico.
class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.label, this.color = AppColors.inkSoft});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.rule),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label, style: TextStyle(fontSize: 11.5, color: color)),
    );
  }
}

/// El PR de la sesión, en el encabezado. Está también en el hilo, pero a los
/// cuarenta mensajes hay que ir a buscarlo: acá se llega de un click desde
/// cualquier punto de la conversación.
class _PullRequestChip extends StatelessWidget {
  const _PullRequestChip({required this.pr});

  final ({int number, String url}) pr;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Abrir ${pr.url}',
      child: InkWell(
        onTap: () => openExternalUrl(pr.url),
        customBorder: AppRadius.control.smoothBorder(),
        child: _HeaderPill(label: 'PR #${pr.number}', color: AppColors.added),
      ),
    );
  }
}

class _EmptyChannel extends StatelessWidget {
  const _EmptyChannel({required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 36,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              t.labelNoSessionOpen,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Cada sesión es un entorno aparte: su propio hilo y su propio '
              'contexto, con toda la configuración de este proyecto.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  WorkspaceService.instance.notifier.openNewSession(projectId),
              icon: const Icon(Icons.add, size: 18),
              label: Text(t.buttonNewSession),
            ),
          ],
        ),
      ),
    );
  }
}

/// An imported project lands without a working directory (paths never
/// travel in the catalog) — nothing can run until the user picks one here.
class _MissingFolderBanner extends StatelessWidget {
  const _MissingFolderBanner({required this.projectId});

  final String projectId;

  Future<void> _pickFolder() async {
    final path = await getDirectoryPath(
      confirmButtonText: 'Usar esta carpeta',
      initialDirectory: WorkspaceRootsService.instance.notifier.lastUsedPath,
    );
    if (path == null) return;
    ProjectsService.instance.notifier.setProjectWorkingDirectory(
      projectId,
      path,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.folder_off_outlined,
            size: 18,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Este proyecto no tiene carpeta de trabajo (vino de un '
              'import). Elegila para poder correr sesiones.',
              style: TextStyle(color: scheme.onErrorContainer, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: _pickFolder,
            child: const Text('Elegir carpeta'),
          ),
        ],
      ),
    );
  }
}

/// El primer hallazgo sin resolver del caso, sobre el compositor.
class _FindingBar extends StatelessWidget {
  const _FindingBar({required this.finding});

  final ResolutionFinding finding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainerLow,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: scheme.error),
            const SizedBox(width: 8),
            Text(
              finding.status == ResolutionFindingStatus.blocked
                  ? 'BLOQUEADO'
                  : 'HALLAZGO',
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 10,
                letterSpacing: 1.1,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                finding.evidence.summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El punto de estado de la pestaña E2E (mockup `06-cabecera-condicional`):
/// rojo mientras el motor no pudo engancharse, dorado mientras corre una
/// tanda, ninguno si no. Aparte, para que el resto del encabezado no tenga
/// que mirar los ViewModels de keel-e2e: una sesión sin pestaña E2E nunca
/// lo construye.
class _E2eStatusDot extends StatelessWidget {
  const _E2eStatusDot();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<KeelE2eHostViewModel, KeelE2eHostState>(
      viewmodel: KeelE2eHostService.instance.notifier,
      build: (hostState, hostViewModel, keepHost) {
        // `LiveRunState` no se exporta desde `keel_e2e_panel.dart` todavía
        // (solo `LiveRunViewModel`): el segundo type argument se infiere sin
        // nombrarlo, apoyado en el tipo estático de `LiveRunService.instance.notifier`.
        return ReactiveViewModelBuilder(
          viewmodel: LiveRunService.instance.notifier,
          build: (liveRunState, liveRunViewModel, keepLiveRun) {
            final dotColor = switch (hostState) {
              HostFailed() => Theme.of(context).colorScheme.error,
              _
                  when liveRunState.runId != null &&
                      liveRunState.report == null =>
                AppColors.brass,
              _ => null,
            };
            if (dotColor == null) return const SizedBox.shrink();
            return Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            );
          },
        );
      },
    );
  }
}

/// Con qué workflow corre esta sesión, como píldora del encabezado, y —
/// mientras no arrancó— el botón para cambiarlo.
///
/// Una vez que la sesión arrancó el flujo queda fijo y su estado vive en la
/// columna de la derecha: la píldora se va del encabezado, salvo que falte
/// el workflow, que es un error que hay que ver.
class _WorkflowChip extends StatelessWidget {
  const _WorkflowChip({
    required this.project,
    required this.session,
    required this.workflow,
  });

  final Project project;
  final Session session;
  final Workflow? workflow;

  Future<void> _pick(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final projects = ProjectsService.instance.notifier;
    final picked = await openWorkflowPicker(
      context,
      options: projects.choosableWorkflowsOf(project),
      currentId: session.workflowId,
      title: t.labelWhichWorkflowRuns,
      note: t.messageWhichWorkflowRunsNote,
      allowAuto: true,
    );
    if (picked == null) return;
    projects.setSessionWorkflow(project.id, session.id, picked);
  }

  @override
  Widget build(BuildContext context) {
    final chip = SessionThreadService.instance.notifier.workflowChipOf(
      session,
      workflow,
    );
    if (!chip.visible) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final name = switch (chip) {
      SessionWorkflowChipView(isAuto: true) => 'automático',
      SessionWorkflowChipView(name: final String name) => name,
      _ => 'sin workflow',
    };
    final color = chip.missing ? scheme.error : AppColors.inkSoft;

    return Tooltip(
      message: chip.canChange
          ? 'Con qué workflow corre esta sesión'
          : 'La sesión ya arrancó con «$name»: el workflow queda fijo',
      child: InkWell(
        onTap: chip.canChange ? () => _pick(context) : null,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            border: Border.all(
              color: chip.missing ? scheme.error : AppColors.rule,
            ),
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              Icon(
                chip.isAuto
                    ? Icons.auto_awesome_outlined
                    : Icons.account_tree_outlined,
                size: 12,
                color: color,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: color),
                ),
              ),
              if (chip.canChange)
                Icon(Icons.unfold_more, size: 12, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
