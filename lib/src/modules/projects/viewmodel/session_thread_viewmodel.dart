import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/file_edit_collector.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/file_editor_window_arguments.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/message_block.dart';
import 'package:keel_core/modules/agents/model/permission_request.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/resolution_finding.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_core/modules/projects/model/session_live_turn.dart';
import 'package:keel_core/modules/projects/model/thread_entry.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/modules/workflows/model/workflow_evaluation.dart';
import 'package:keel_core/shared/shared.dart';
import 'package:keel_core/modules/projects/model/session_tab.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/modules/projects/model/closing/session_closing_summary.dart';
import 'package:keel_core/modules/projects/model/session_plan_item.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_item_text.dart';
import 'package:keel_ui/src/modules/projects/model/thread/plan_notice.dart';
import 'package:keel_ui/src/modules/projects/model/thread/plan_notice_text.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_row.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_view.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_tools_entry.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_crew_entry.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step_item.dart';
import 'package:keel_ui/src/modules/projects/model/thread/timeline_rail.dart';
import 'package:keel_ui/src/core/services/app_window_service.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_closing_reader.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// El turno abierto, resuelto contra los miembros de la sesión.
class SessionLiveTurnView {
  const SessionLiveTurnView({
    required this.clockKey,
    required this.memberIndex,
    required this.name,
    required this.phase,
    required this.awaitingOutput,
    this.activity,
    this.reasoning,
  });

  /// De qué turno es el cronómetro: sesión y miembro.
  final String clockKey;
  final int memberIndex;
  final String name;
  final TurnPhase phase;

  /// Pensando y sin nada que mostrar todavía: se espera al proveedor.
  final bool awaitingOutput;
  final String? activity;
  final String? reasoning;
}

/// Lo que rodea al hilo: el turno en vivo y las tarjetas que esperan algo
/// del usuario.
class SessionChannelView {
  const SessionChannelView({
    this.running = false,
    this.liveTurn,
    this.decision,
    this.decisionHandle,
    this.decisionBadge,
    this.permission,
    this.showPlanBanner = false,
    this.finding,
  });

  final bool running;
  final SessionLiveTurnView? liveTurn;

  /// Lo que un agente pidió y sin lo cual su nodo no sigue. Va antes que el
  /// permiso y que el plan: es un turno suspendido esperándote de verdad.
  final SessionDecision? decision;

  /// Quién pidió la decisión.
  final String? decisionHandle;

  /// The asker's badge, for the question card in its color.
  final ThreadAgentBadge? decisionBadge;
  final PermissionRequest? permission;

  /// Una tarjeta a la vez: el permiso le gana a la decisión sobre un plan.
  final bool showPlanBanner;

  /// El primer hallazgo sin resolver, visible donde se le puede responder
  /// al dueño del caso. Solo con la sesión quieta.
  final ResolutionFinding? finding;
}

/// El encabezado de la sesión, resuelto.
class SessionHeaderView {
  const SessionHeaderView({
    this.subtitle,
    this.contextPercent,
    this.contextUsed,
    this.contextTotal,
    this.pullRequest,
  });

  /// El título de la sesión, o el propósito del proyecto sin sesión. Null:
  /// no hay sesión ni propósito.
  final String? subtitle;
  final int? contextPercent;

  /// Tokens usados y techo, con separador de miles. Null si no se midió.
  final String? contextUsed;
  final String? contextTotal;

  /// El pull request que abrió esta sesión, si alguno lo nombró en el hilo.
  final ({int number, String url})? pullRequest;
}

/// Qué dice el placeholder del compositor de la sesión.
enum SessionComposerPlaceholder {
  createSession,
  askForPlan,
  firstPrompt,
  message,
}

/// Qué dice la línea bajo el compositor.
enum SessionComposerHint { createdByButton, preflight, activeStep }

class SessionComposerView {
  const SessionComposerView({
    required this.running,
    required this.placeholder,
    required this.hint,
  });

  final bool running;
  final SessionComposerPlaceholder placeholder;
  final SessionComposerHint hint;
}

/// Con qué workflow corre la sesión, como píldora del encabezado.
class SessionWorkflowChipView {
  const SessionWorkflowChipView({
    required this.visible,
    required this.canChange,
    required this.missing,
    required this.isAuto,
    this.name,
  });

  /// Una vez que la sesión arrancó, el flujo queda fijo y su estado vive en
  /// la columna de la derecha: la píldora solo se ve mientras se puede
  /// elegir, o si falta el workflow.
  final bool visible;

  /// Cambiarlo con pasos ya corridos dejaría medio hilo hecho por una fila
  /// de agentes y la otra mitad por otra. La excepción es el modo
  /// automático: si el evaluador no pudo elegir, esto es lo que la sesión
  /// espera.
  final bool canChange;

  /// Sin workflow resuelto y no es el modo automático: un error a la vista.
  final bool missing;
  final bool isAuto;

  /// El nombre del workflow; null en automático o si falta.
  final String? name;
}

/// Qué muestra el cuerpo del canal: el hilo, una de sus vistas de reporte,
/// el mapa o el panel de keel-e2e. Hilo, Cambios, Herramientas y Uso son el
/// mismo canal ([SessionTab.chat]) visto de cuatro formas.
enum SessionThreadTab { thread, changes, tools, usage, map, e2e }

/// Los filtros y la pestaña del hilo, por sesión.
class SessionThreadState {
  const SessionThreadState({
    this.filters = const {},
    this.tabs = const {},
    this.focusedSteps = const {},
  });

  final Map<String, ThreadFilter> filters;

  /// La vista del canal elegida en cada sesión, entre las cuatro de
  /// [SessionTab.chat].
  final Map<String, SessionThreadTab> tabs;

  /// El paso ([ThreadStep.key]) al que el hilo tiene que llevar y resaltar
  /// en cada sesión: lo pide «Ir al paso en el hilo» del plan, y se borra
  /// cuando el hilo ya lo mostró.
  final Map<String, String> focusedSteps;

  ThreadFilter filterOf(String sessionId) =>
      filters[sessionId] ?? const ThreadFilter();

  SessionThreadTab channelTabOf(String sessionId) =>
      tabs[sessionId] ?? SessionThreadTab.thread;

  String? focusedStepOf(String sessionId) => focusedSteps[sessionId];

  SessionThreadState withFilter(String sessionId, ThreadFilter filter) =>
      copyWith(filters: {...filters, sessionId: filter});

  SessionThreadState withTab(String sessionId, SessionThreadTab tab) =>
      copyWith(tabs: {...tabs, sessionId: tab});

  SessionThreadState withFocus(String sessionId, String? stepKey) => copyWith(
    focusedSteps: {
      for (final entry in focusedSteps.entries)
        if (entry.key != sessionId) entry.key: entry.value,
      sessionId: ?stepKey,
    },
  );

  SessionThreadState copyWith({
    Map<String, ThreadFilter>? filters,
    Map<String, SessionThreadTab>? tabs,
    Map<String, String>? focusedSteps,
  }) => SessionThreadState(
    filters: filters ?? this.filters,
    tabs: tabs ?? this.tabs,
    focusedSteps: focusedSteps ?? this.focusedSteps,
  );
}

/// Todo lo que el canal de una sesión necesita resuelto para dibujarse: el
/// hilo armado y filtrado, quién habla y en qué paso, el turno en vivo, las
/// tarjetas pendientes, el encabezado y el compositor. Los widgets solo
/// dibujan lo que esto les da.
class SessionThreadViewModel extends ViewModel<SessionThreadState> {
  SessionThreadViewModel() : super(const SessionThreadState());

  final _activity = ThreadActivityReader();
  final _closing = SessionClosingReader();

  /// The clock the open steps are measured against. A golden of a running
  /// session pins it: with the real one the image changes every minute.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  @override
  void init() => LineCountCache.addListener(_onExactLineCounts);

  @override
  void dispose() {
    LineCountCache.removeListener(_onExactLineCounts);
    super.dispose();
  }

  /// An exact line count replaced the estimate the open thread shows: the
  /// cached view has the old number, so it is rebuilt.
  void _onExactLineCounts() {
    _lastView = null;
    updateState(data);
  }

  ThreadFilter filterOf(String sessionId) => data.filterOf(sessionId);

  void toggleAuthor(String sessionId, String profileId) {
    final filter = data.filterOf(sessionId);
    _setFilter(
      sessionId,
      filter.copyWith(
        authorIds: filter.authorIds.contains(profileId)
            ? ({...filter.authorIds}..remove(profileId))
            : {...filter.authorIds, profileId},
      ),
    );
  }

  void toggleNode(String sessionId, String nodeId) {
    final filter = data.filterOf(sessionId);
    _setFilter(
      sessionId,
      filter.copyWith(
        nodeIds: filter.nodeIds.contains(nodeId)
            ? ({...filter.nodeIds}..remove(nodeId))
            : {...filter.nodeIds, nodeId},
      ),
    );
  }

  void setShowSystem(String sessionId, bool show) => _setFilter(
    sessionId,
    data.filterOf(sessionId).copyWith(showSystem: show),
  );

  void setShowSubagents(String sessionId, bool show) => _setFilter(
    sessionId,
    data.filterOf(sessionId).copyWith(showSubagents: show),
  );

  void resetFilter(String sessionId) =>
      _setFilter(sessionId, const ThreadFilter());

  void _setFilter(String sessionId, ThreadFilter filter) =>
      transformState((state) => state.withFilter(sessionId, filter));

  /// La pestaña que se ve. El mapa y E2E los decide el proyecto
  /// ([SessionTab]), porque el flujo salta solo a E2E; dentro del canal, la
  /// vista que se eligió en esta sesión.
  SessionThreadTab tabOf(String sessionId, SessionTab projectTab) =>
      switch (projectTab) {
        SessionTab.map => SessionThreadTab.map,
        SessionTab.e2e => SessionThreadTab.e2e,
        SessionTab.chat => data.channelTabOf(sessionId),
      };

  void selectTab(String projectId, String sessionId, SessionThreadTab tab) {
    ProjectsService.instance.notifier.setTab(projectId, switch (tab) {
      SessionThreadTab.map => SessionTab.map,
      SessionThreadTab.e2e => SessionTab.e2e,
      SessionThreadTab.thread ||
      SessionThreadTab.changes ||
      SessionThreadTab.tools ||
      SessionThreadTab.usage => SessionTab.chat,
    });
    switch (tab) {
      case SessionThreadTab.map || SessionThreadTab.e2e:
        return;
      case SessionThreadTab.thread ||
          SessionThreadTab.changes ||
          SessionThreadTab.tools ||
          SessionThreadTab.usage:
        transformState((state) => state.withTab(sessionId, tab));
    }
  }

  /// Lleva el hilo de la sesión al paso [stepKey] y lo resalta: abre la
  /// sesión, elige la pestaña «Hilo» y deja pedido el paso para que la lista
  /// lo muestre.
  void focusStep(String projectId, String sessionId, String stepKey) {
    WorkspaceService.instance.notifier.openSession(projectId, sessionId);
    selectTab(projectId, sessionId, SessionThreadTab.thread);
    transformState((state) => state.withFocus(sessionId, stepKey));
  }

  /// El hilo ya mostró el paso pedido: se borra para que pedirlo de nuevo
  /// vuelva a llevar a él.
  void clearFocus(String sessionId) =>
      transformState((state) => state.withFocus(sessionId, null));

  /// Lo que la tarjeta de cambios de una sesión puede hacer con un archivo:
  /// la pregunta sobre una línea y la edición a mano van al miembro que lo
  /// cambió por última vez en la sesión abierta, y «Abrir» lo abre en la
  /// ventana del editor con ese mismo destino.
  FileChangeActions fileActionsOf(String projectId) {
    final projects = ProjectsService.instance.notifier;
    return FileChangeActions(
      workingDirectory: projects.workingDirectoryOf(projectId),
      onAskAboutLine:
          ({
            required filePath,
            required lineNumber,
            required lineContent,
            required question,
          }) => projects.askAboutLine(
            projectId,
            profileId: _editorOf(projectId, filePath),
            filePath: filePath,
            lineNumber: lineNumber,
            lineContent: lineContent,
            question: question,
          ),
      onManualEditSaved:
          ({
            required filePath,
            required beforeContent,
            required afterContent,
          }) => projects.recordManualEdit(
            projectId,
            profileId: _editorOf(projectId, filePath),
            filePath: filePath,
          ),
      onOpenInWindow: (edit) => unawaited(
        openAppWindow(
          FileEditorWindowArguments(
            fileEdit: edit,
            agentId: '',
            projectId: projectId,
            profileId: _editorOf(projectId, edit.path),
            localeCode: SettingsService.instance.notifier.data.language,
          ),
        ),
      ),
    );
  }

  /// Quién cambió [filePath] por última vez en la sesión abierta de
  /// [projectId]; si nadie (o ya no es miembro), el dueño del caso, o el
  /// primer miembro. Vacío si la sesión no tiene miembros.
  String _editorOf(String projectId, String filePath) {
    final projects = ProjectsService.instance.notifier;
    final project = projects.data.projects
        .where((candidate) => candidate.id == projectId)
        .firstOrNull;
    final session = project?.activeSession;
    if (project == null || session == null) return '';
    final members = projects.membersOf(project, session: session);
    final memberIds = {for (final member in members) member.id};
    final root = projects.workingDirectoryOf(projectId);
    final editor = session.messages.reversed
        .where(
          (message) =>
              message.role == ChatRole.assistant &&
              memberIds.contains(message.authorProfileId) &&
              message.fileEdits.any(
                (edit) =>
                    FileEditCollector.resolvePath(edit.path, root) == filePath,
              ),
        )
        .firstOrNull
        ?.authorProfileId;
    return editor ??
        memberForRole(members, session.resolutionCase?.ownerRole ?? '')?.id ??
        members.firstOrNull?.id ??
        '';
  }

  /// La sesión lista para dibujar: el encabezado, el equipo, las filas de
  /// la línea de tiempo filtradas como las dejó el usuario (del más nuevo al
  /// más viejo, para la lista invertida) y la pestaña «Herramientas».
  /// La última vista armada y con qué se armó: la vista se pide en cada
  /// dibujo, y rearmarla (diffs, grafo, pasos) con la misma sesión trababa
  /// el hilo principal. El estado es inmutable: si la sesión, el workflow,
  /// los miembros y el filtro son los mismos objetos, la vista es la misma.
  ({
    Session session,
    Workflow? workflow,
    List<AgentProfile> members,
    List<AgentProfile> allProfiles,
    Object filter,
    SessionTimelineView view,
  })?
  _lastView;

  SessionTimelineView timelineViewOf({
    required Session session,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required List<AgentProfile> allProfiles,
  }) {
    final filter = data.filterOf(session.id);
    if (_lastView case final last?
        when identical(last.session, session) &&
            identical(last.workflow, workflow) &&
            _sameItems(last.members, members) &&
            _sameItems(last.allProfiles, allProfiles) &&
            identical(last.filter, filter)) {
      return last.view;
    }
    final view = _buildTimelineView(
      session: session,
      workflow: workflow,
      members: members,
      allProfiles: allProfiles,
    );
    _lastView = (
      session: session,
      workflow: workflow,
      members: members,
      allProfiles: allProfiles,
      filter: filter,
      view: view,
    );
    return view;
  }

  /// Las mismas instancias en el mismo orden: `membersOf` arma una lista
  /// nueva en cada dibujo, pero los perfiles son los mismos objetos.
  static bool _sameItems<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (!identical(a[index], b[index])) return false;
    }
    return true;
  }

  SessionTimelineView _buildTimelineView({
    required Session session,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required List<AgentProfile> allProfiles,
  }) {
    final timeline = timelineOf(
      session: session,
      workflow: workflow,
      members: members,
      allProfiles: allProfiles,
    );
    final filter = data.filterOf(session.id);
    final resolution = session.resolutionCase;
    final caseNodes = resolution?.nodes ?? const <WorkNode>[];
    final ownerId = memberForRole(members, resolution?.ownerRole ?? '')?.id;
    final firstOpen = caseNodes.indexWhere(
      (node) => node.status != WorkNodeStatus.done,
    );
    final messages = session.messages;
    final startedAt = messages.firstOrNull?.timestamp;
    final endedAt = session.isRunning
        ? now()
        : messages.lastOrNull?.timestamp.add(
            Duration(milliseconds: messages.lastOrNull?.durationMs ?? 0),
          );

    return SessionTimelineView(
      timeline: timeline,
      rows: _rowsOf(
        timeline: timeline,
        session: session,
        workflow: workflow,
        members: members,
        allProfiles: allProfiles,
        filter: filter,
      ).reversed.toList(),
      crew: [
        for (final badge in timeline.crew)
          ThreadCrewEntry(
            badge: badge,
            isOwner: badge.profileId == ownerId,
            isSelected: filter.authorIds.contains(badge.profileId),
            hasTakenPart: _participantsOf(session).contains(badge.profileId),
          ),
      ],
      toolEntries: _toolEntriesOf(timeline),
      filter: filter,
      filterNodes: {
        for (final step in timeline.steps)
          if (!step.isFree) (id: step.workNodeId, title: step.title),
      }.toList(),
      workflowName: workflow?.name ?? '',
      stepCount: caseNodes.length,
      stepNumber: firstOpen < 0 ? caseNodes.length : firstOpen + 1,
      durationMs: switch ((startedAt, endedAt)) {
        (final DateTime from, final DateTime to) =>
          to.difference(from).inMilliseconds.clamp(0, 1 << 52),
        _ => 0,
      },
    );
  }

  /// Quiénes hablaron en la sesión o lanzaron un subagente.
  Set<String> _participantsOf(Session session) => {
    for (final message in session.messages)
      if (message.authorProfileId case final String id) id,
    for (final subagent in session.subagents) subagent.parentProfileId,
  };

  /// Las filas de la línea de tiempo, de la más vieja a la más nueva. La
  /// línea del riel sigue de una fila a la de abajo solo si las dos están
  /// dentro de un paso.
  List<SessionTimelineRow> _rowsOf({
    required SessionTimeline timeline,
    required Session session,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required List<AgentProfile> allProfiles,
    required ThreadFilter filter,
  }) {
    final memberIds = [for (final member in members) member.id];
    final resolution = session.resolutionCase;
    final retryable =
        !session.isRunning &&
        (resolution?.status ?? ResolutionCaseStatus.completed) !=
            ResolutionCaseStatus.completed;
    final lastRunKey = timeline.steps
        .where(
          (step) => !step.isFree && step.status != ThreadStepStatus.pending,
        )
        .lastOrNull
        ?.key;
    final nextNode = resolution?.nodes
        .where((node) => node.status == WorkNodeStatus.pending)
        .firstOrNull;
    final context = (
      session: session,
      memberIds: memberIds,
      members: members,
      allProfiles: allProfiles,
      filter: filter,
      retryable: retryable,
      canContinue:
          !session.isRunning &&
          resolution?.status == ResolutionCaseStatus.active,
      lastRunKey: lastRunKey,
      nextTitle: nextNode == null
          ? ''
          : stepTitleOf(workflow, nextNode.id, nextNode),
    );
    final attached = {
      for (final step in timeline.steps)
        for (final subagent in step.subagents) subagent.id,
    };
    // Un subagente que no cae en ningún paso (abierto antes del primer
    // mensaje, o desde un nodo que ya no está) igual se ve: suelto, en su
    // hora.
    final orphans = [
      for (final subagent in session.subagents)
        if (!attached.contains(subagent.id) && filter.admitsSubagent(subagent))
          subagent,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final drafts = <SessionTimelineRow>[];
    void addOrphansBefore(DateTime? at) {
      while (orphans.isNotEmpty &&
          (at == null || orphans.first.startedAt.isBefore(at))) {
        final orphan = orphans.removeAt(0);
        drafts.add(
          TimelineSubagentRow(
            key: 'subagent:${orphan.id}',
            rail: TimelineRail.none.copyWith(endsStep: true),
            view: _activity.subagentViewOf(
              orphan,
              parentPaletteIndex: authorPaletteIndex(
                orphan.parentProfileId,
                memberIds,
              ),
              siblings: session.subagents,
              now: now(),
            ),
          ),
        );
      }
    }

    for (final step in timeline.steps) {
      if (step.startedAt case final startedAt?) addOrphansBefore(startedAt);
      if (_isStepVisible(step, filter)) {
        drafts.addAll(_stepRowsOf(step, context));
      }
    }
    addOrphansBefore(null);
    return [
      for (final (index, row) in drafts.indexed)
        _withContinues(
          row,
          row.rail.isRailed &&
              (drafts.elementAtOrNull(index + 1)?.rail.isRailed ?? false),
        ),
    ];
  }

  /// Con un filtro por paso, solo esos pasos (la conversación suelta queda:
  /// es lo que se pidió). Con un filtro por autor, un paso sin nada de los
  /// elegidos se va entero, cabeza incluida.
  static bool _isStepVisible(ThreadStep step, ThreadFilter filter) {
    if (step.isFree) return true;
    if (filter.nodeIds.isNotEmpty &&
        !filter.nodeIds.contains(step.workNodeId)) {
      return false;
    }
    if (filter.authorIds.isEmpty) return true;
    return filter.authorIds.contains(step.owner?.profileId) ||
        step.messages.any(
          (message) =>
              message.role == ChatRole.assistant && filter.admits(message),
        );
  }

  List<SessionTimelineRow> _stepRowsOf(
    ThreadStep step,
    ({
      Session session,
      List<String> memberIds,
      List<AgentProfile> members,
      List<AgentProfile> allProfiles,
      ThreadFilter filter,
      bool retryable,
      bool canContinue,
      String? lastRunKey,
      String nextTitle,
    })
    context,
  ) {
    final body = step.isFree ? TimelineRail.none : const TimelineRail();
    final foldKey = step.toolRows.length > ThreadActivityReader.foldAbove
        ? 'step:${context.session.id}:${step.key}'
        : '';
    final subagentIds = {for (final subagent in step.subagents) subagent.id};
    final pendingSubagents = [
      for (final subagent in step.subagents)
        if (context.filter.admitsSubagent(subagent)) subagent,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final verdict = step.verdict;
    final rows = <SessionTimelineRow>[
      if (!step.isFree)
        TimelineStepHeadRow(
          key: TimelineStepHeadRow.keyOf(step.key),
          rail: TimelineRail(dot: step.status),
          step: step,
          foldKey: foldKey,
        ),
    ];

    void flushSubagentsBefore(DateTime? at) {
      while (pendingSubagents.isNotEmpty &&
          (at == null || !pendingSubagents.first.startedAt.isAfter(at))) {
        final next = pendingSubagents.removeAt(0);
        rows.add(
          TimelineSubagentRow(
            key: 'subagent:${next.id}',
            rail: body,
            view: _activity.subagentViewOf(
              next,
              parentPaletteIndex: authorPaletteIndex(
                next.parentProfileId,
                context.memberIds,
              ),
              siblings: step.subagents,
              now: now(),
            ),
          ),
        );
      }
    }

    for (final message in step.messages) {
      if (!context.filter.admits(message)) continue;
      // The docked card already shows this question, with its answer field.
      if (_mirrorsShownQuestion(message, context.session)) continue;
      flushSubagentsBefore(message.timestamp);
      rows.add(switch (message.role) {
        ChatRole.system => _noticeRowOf(message, rail: body, context: context),
        ChatRole.user ||
        ChatRole.assistant ||
        ChatRole.error ||
        ChatRole.blocked => _messageRowOf(
          message,
          step: step,
          rail: body,
          foldKey: foldKey,
          hiddenCallIds: subagentIds,
          context: context,
        ),
      });
    }
    flushSubagentsBefore(null);

    if (step.touchesCode) {
      rows.add(
        TimelineReportsRow(
          key: 'reports:${step.key}',
          rail: body,
          changes: step.fileChanges,
          impact: step.impactGraph,
        ),
      );
    }
    if (verdict != null) {
      rows.add(
        TimelineVerdictRow(
          key: 'verdict:${step.key}',
          rail: body,
          verdict: verdict,
          outcomeSource: _activity.outcomeSourceOf(
            step.messages
                    .where((message) => message.timestamp == verdict.at)
                    .firstOrNull
                    ?.text ??
                '',
          ),
          canContinue: context.canContinue && step.key == context.lastRunKey,
          nextTitle: context.nextTitle,
        ),
      );
    }
    if (rows.lastOrNull case final last?) {
      rows[rows.length - 1] = _withRail(
        last,
        last.rail.copyWith(endsStep: true),
      );
    }
    return rows;
  }

  /// A Keel notice; the plan and an agent's question carry what their
  /// cards draw.
  TimelineNoticeRow _noticeRowOf(
    ChatMessage message, {
    required TimelineRail rail,
    required ({
      Session session,
      List<String> memberIds,
      List<AgentProfile> members,
      List<AgentProfile> allProfiles,
      ThreadFilter filter,
      bool retryable,
      bool canContinue,
      String? lastRunKey,
      String nextTitle,
    })
    context,
  }) => TimelineNoticeRow(
    key: 'notice:${message.id}',
    rail: rail,
    message: message,
    plan: switch (message.text.toPlanNoticeDraft()) {
      final draft? => _planNoticeOf(
        draft,
        session: context.session,
        members: context.members,
        memberIds: context.memberIds,
      ),
      null => null,
    },
    question: switch (message.text.toAgentQuestion()) {
      final asked? => AgentQuestionNotice(
        asker: _memberBadgeOf(
          context.members
              .where((member) => member.name == asked.handle)
              .firstOrNull,
          context.memberIds,
        ),
        askerName: asked.handle,
        body: asked.body,
        askedAt: message.timestamp,
        isWaiting: context.session.pendingDecisions.any(
          (decision) =>
              decision.kind == SessionDecisionKind.question &&
              decision.detail.trim() == asked.body,
        ),
      ),
      null => null,
    },
  );

  /// The plan notice matched to the session's plan: each point's state and
  /// owner come from the plan when its text is there, else from the notice.
  PlanNotice _planNoticeOf(
    PlanNoticeDraft draft, {
    required Session session,
    required List<AgentProfile> members,
    required List<String> memberIds,
  }) {
    final byText = {
      for (final item in session.plan) normalizeForMatch(item.text): item,
    };
    final current = session.isRunning
        ? session.plan.where((item) => item.pending).firstOrNull
        : null;
    final points = [
      for (final (index, line) in draft.lines.indexed)
        _planPointOf(
          index + 1,
          line,
          byText[normalizeForMatch(line.text)],
          current: current,
          members: members,
          memberIds: memberIds,
        ),
    ];
    final ticket = [
      for (final line in draft.lines)
        if (line.text.planTicketKey case final key when key.isNotEmpty) key,
    ].firstOrNull;
    final title = session.title.trim();
    return PlanNotice(
      done: draft.done ?? points.where((point) => point.status == .done).length,
      running: points.where((point) => point.status == .running).length,
      total: draft.total,
      points: points,
      subject: [
        if (ticket != null && !title.contains(ticket)) ticket,
        if (title.isNotEmpty) title,
      ].join(' · '),
      trailing: draft.trailing,
    );
  }

  PlanNoticePoint _planPointOf(
    int number,
    PlanNoticeLine line,
    SessionPlanItem? item, {
    required SessionPlanItem? current,
    required List<AgentProfile> members,
    required List<String> memberIds,
  }) {
    final role = item?.ownerRole ?? line.role;
    final split = line.text.toPlanLead();
    return PlanNoticePoint(
      number: number,
      status: switch (item) {
        SessionPlanItem(discarded: true) => .discarded,
        SessionPlanItem(done: true) => .done,
        final SessionPlanItem open when open == current => .running,
        SessionPlanItem() => .pending,
        null => line.status,
      },
      lead: split.lead,
      rest: split.rest.toPlanSegments(),
      owner: _memberBadgeOf(memberForRole(members, role), memberIds),
      ownerRole: role,
    );
  }

  ThreadAgentBadge? _memberBadgeOf(
    AgentProfile? member,
    List<String> memberIds,
  ) => member == null ? null : _activity.badgeOf(member, memberIds);

  /// «@agente necesita tu respuesta: …» while that very question is the one
  /// the docked card shows.
  static bool _mirrorsShownQuestion(ChatMessage message, Session session) {
    if (message.role != ChatRole.system) return false;
    final asked = message.text.toAgentQuestion();
    final shown = session.pendingDecisions.firstOrNull;
    return asked != null &&
        shown != null &&
        shown.kind == SessionDecisionKind.question &&
        shown.detail.trim() == asked.body &&
        shown.workNodeId == (message.workNodeId ?? shown.workNodeId);
  }

  TimelineMessageRow _messageRowOf(
    ChatMessage message, {
    required ThreadStep step,
    required TimelineRail rail,
    required String foldKey,
    required Set<String> hiddenCallIds,
    required ({
      Session session,
      List<String> memberIds,
      List<AgentProfile> members,
      List<AgentProfile> allProfiles,
      ThreadFilter filter,
      bool retryable,
      bool canContinue,
      String? lastRunKey,
      String nextTitle,
    })
    context,
  }) {
    final author = _badgeOf(
      context.allProfiles,
      message.authorProfileId,
      context.memberIds,
    );
    final askedBy = _badgeOf(
      context.allProfiles,
      message.consultOfProfileId,
      context.memberIds,
    );
    final failed =
        message.role == ChatRole.error || message.role == ChatRole.blocked;
    return TimelineMessageRow(
      key: 'message:${message.id}',
      rail: rail,
      message: message,
      parts: _activity.partsOf(
        message,
        foldKey: foldKey,
        hiddenCallIds: hiddenCallIds,
        withoutVerdict: step.verdict?.at == message.timestamp,
      ),
      author: author,
      askedBy: askedBy,
      showByline:
          step.isFree ||
          askedBy != null ||
          author?.profileId != step.owner?.profileId,
      nodeTitle: step.isFree ? null : step.title,
      canRetry: context.retryable && !step.isFree && failed,
    );
  }

  static SessionTimelineRow _withContinues(
    SessionTimelineRow row,
    bool continues,
  ) => _withRail(row, row.rail.copyWith(continues: continues));

  static SessionTimelineRow _withRail(
    SessionTimelineRow row,
    TimelineRail rail,
  ) => switch (row) {
    TimelineStepHeadRow() => row.copyWith(rail: rail),
    TimelineMessageRow() => row.copyWith(rail: rail),
    TimelineSubagentRow() => row.copyWith(rail: rail),
    TimelineReportsRow() => row.copyWith(rail: rail),
    TimelineVerdictRow() => row.copyWith(rail: rail),
    TimelineNoticeRow() => row.copyWith(rail: rail),
  };

  /// La pestaña «Herramientas»: un grupo por categoría (internas, skills,
  /// MCP, Keel) con sus totales y sus llamadas en orden.
  List<SessionToolsEntry> _toolEntriesOf(SessionTimeline timeline) {
    final rows = [for (final step in timeline.steps) ...step.toolRows];
    return [
      for (final category in ThreadToolCategory.values)
        if (rows.where((row) => row.category == category).toList()
            case final grouped when grouped.isNotEmpty) ...[
          SessionToolsGroupHead(
            category: category,
            count: grouped.length,
            totals: _activity.totalsOf(grouped),
          ),
          ...grouped.map(SessionToolsCall.new),
        ],
    ];
  }

  /// La sesión como línea de tiempo por paso: cada paso con su dueño, su
  /// texto y sus herramientas en orden, sus subagentes, sus cambios, dónde
  /// impacta y su veredicto; y el equipo, el uso y los cambios de toda la
  /// sesión. Ver [SessionTimeline].
  SessionTimeline timelineOf({
    required Session session,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required List<AgentProfile> allProfiles,
  }) {
    final memberIds = [for (final member in members) member.id];
    final caseNodes = session.resolutionCase?.nodes ?? const <WorkNode>[];
    final segments = _stepSegmentsOf(session.messages);
    final lastSegmentOfNode = {
      for (final (index, segment) in segments.indexed) segment.nodeId: index,
    };
    final now = this.now();

    final steps = [
      for (final (index, segment) in segments.indexed)
        _stepOf(
          segment: segment,
          nextStart: segments
              .elementAtOrNull(index + 1)
              ?.messages
              .first
              .timestamp,
          node: caseNodes
              .where((node) => node.id == segment.nodeId)
              .firstOrNull,
          isLatestRunOfNode: lastSegmentOfNode[segment.nodeId] == index,
          isLastSegment: index == segments.length - 1,
          session: session,
          workflow: workflow,
          memberIds: memberIds,
          allProfiles: allProfiles,
          now: now,
        ),
      for (final node in caseNodes)
        if (node.status == WorkNodeStatus.pending &&
            !lastSegmentOfNode.containsKey(node.id))
          ThreadStep(
            workNodeId: node.id,
            title: stepTitleOf(workflow, node.id, node),
            status: ThreadStepStatus.pending,
            owner: _badgeOf(allProfiles, node.ownerProfileId, memberIds),
          ),
    ];

    final allRows = [for (final step in steps) ...step.toolRows];
    return SessionTimeline(
      steps: steps,
      crew: [
        for (final member in members) _activity.badgeOf(member, memberIds),
      ],
      usage: _usageRowsOf(session, allProfiles, memberIds, now),
      subagentCount: session.subagents.length,
      toolTotals: _activity.totalsOf(allRows),
      toolCallCount: allRows.length,
      fileChanges: _activity.fileChangesOf([
        for (final message in session.messages) ...message.fileEdits,
      ]),
    );
  }

  /// Los mensajes cortados en tramos consecutivos del mismo nodo. Un mensaje
  /// sin nodo (el pedido del usuario) arma su propio tramo con id vacío,
  /// salvo que lo hayas escrito con un paso corriendo y lo que sigue sea de
  /// ese mismo paso: entonces es parte del paso y no lo parte en dos.
  static List<({String nodeId, List<ChatMessage> messages})> _stepSegmentsOf(
    List<ChatMessage> messages,
  ) {
    final segments = <({String nodeId, List<ChatMessage> messages})>[];
    for (final (index, message) in messages.indexed) {
      final current = segments.lastOrNull;
      final nodeId =
          message.workNodeId ??
          _carriedNodeOf(messages, index, current?.nodeId ?? '');
      if (current != null && current.nodeId == nodeId) {
        current.messages.add(message);
      } else {
        segments.add((nodeId: nodeId, messages: [message]));
      }
    }
    return segments;
  }

  /// El nodo abierto, para un mensaje tuyo sin nodo cuyo siguiente mensaje
  /// de un agente sigue en ese nodo; vacío si no.
  static String _carriedNodeOf(
    List<ChatMessage> messages,
    int index,
    String openNodeId,
  ) {
    if (openNodeId.isEmpty || messages[index].role != ChatRole.user) return '';
    final next = messages
        .skip(index + 1)
        .where((message) => message.role != ChatRole.user)
        .firstOrNull;
    return next?.workNodeId == openNodeId ? openNodeId : '';
  }

  ThreadStep _stepOf({
    required ({String nodeId, List<ChatMessage> messages}) segment,
    required DateTime? nextStart,
    required WorkNode? node,
    required bool isLatestRunOfNode,
    required bool isLastSegment,
    required Session session,
    required Workflow? workflow,
    required List<String> memberIds,
    required List<AgentProfile> allProfiles,
    required DateTime now,
  }) {
    final messages = segment.messages;
    final nodeId = segment.nodeId;
    final title = stepTitleOf(workflow, nodeId, node);
    final status = _stepStatusOf(
      node: isLatestRunOfNode ? node : null,
      lastRole: messages.last.role,
      isOpen: isLatestRunOfNode && isLastSegment && session.isRunning,
      hasNode: isLatestRunOfNode && node != null,
    );
    final ownerId =
        messages
            .where((message) => message.role == ChatRole.assistant)
            .map((message) => message.authorProfileId)
            .nonNulls
            .firstOrNull ??
        node?.ownerProfileId;
    final owner = _badgeOf(allProfiles, ownerId, memberIds);

    final items = <ThreadStepItem>[];
    final rows = <ThreadToolRow>[];
    for (final message in messages) {
      if (message.role == ChatRole.system) continue;
      final author = _badgeOf(allProfiles, message.authorProfileId, memberIds);
      for (final block in message.blocks) {
        switch (block) {
          case MessageTextBlock(text: final text) when text.trim().isNotEmpty:
            items.add(
              ThreadStepText(
                messageId: message.id,
                role: message.role,
                text: text,
                at: message.timestamp,
                author: author,
              ),
            );
          case MessageToolBlock():
            final row = _activity.rowOf(block);
            rows.add(row);
            items.add(ThreadStepTool(messageId: message.id, row: row));
          case MessageTextBlock() || MessageFileEditBlock():
            break;
        }
      }
    }

    final startedAt = messages.first.timestamp;
    final endedAt = status == ThreadStepStatus.running
        ? now
        : messages
              .map(
                (message) => message.timestamp.add(
                  Duration(milliseconds: message.durationMs ?? 0),
                ),
              )
              .reduce((a, b) => a.isAfter(b) ? a : b);
    final changes = _activity.fileChangesOf([
      for (final message in messages) ...message.fileEdits,
    ]);

    return ThreadStep(
      workNodeId: nodeId,
      title: title,
      status: status,
      owner: owner,
      startedAt: startedAt,
      durationMs: endedAt
          .difference(startedAt)
          .inMilliseconds
          .clamp(0, 1 << 52),
      items: items,
      toolRows: rows,
      toolTotals: _activity.totalsOf(rows),
      subagents: [
        for (final subagent in session.subagents)
          if ((subagent.parentWorkNodeId ?? '') == nodeId &&
              !subagent.startedAt.isBefore(startedAt) &&
              (nextStart == null || subagent.startedAt.isBefore(nextStart)))
            subagent,
      ],
      fileChanges: changes,
      impactGraph: _activity.impactOf(rows: rows, changes: changes),
      verdict: _activity.verdictOf(
        messages: messages,
        title: title,
        authorName: owner?.name ?? '',
      ),
      notices: [
        for (final message in messages)
          if (message.role == ChatRole.system) message,
      ],
      messages: messages,
    );
  }

  /// Cómo quedó un paso. El tramo más reciente de un nodo del caso dice lo
  /// que dice el nodo; un tramo anterior del mismo nodo (antes de una vuelta
  /// de revisión) ya terminó; sin caso, corre si es el último tramo de una
  /// sesión que corre, y falló si cerró con un error.
  static ThreadStepStatus _stepStatusOf({
    required WorkNode? node,
    required ChatRole lastRole,
    required bool isOpen,
    required bool hasNode,
  }) {
    final endedInError =
        lastRole == ChatRole.error || lastRole == ChatRole.blocked;
    return switch ((node?.status, hasNode, isOpen, endedInError)) {
      (WorkNodeStatus.done, true, _, _) => ThreadStepStatus.done,
      (WorkNodeStatus.blocked, true, _, _) => ThreadStepStatus.failed,
      (WorkNodeStatus.pending, true, _, _) => ThreadStepStatus.pending,
      (WorkNodeStatus.running || WorkNodeStatus.paused, true, _, _) =>
        ThreadStepStatus.running,
      (_, _, true, _) => ThreadStepStatus.running,
      (_, _, false, true) => ThreadStepStatus.failed,
      (_, _, false, false) => ThreadStepStatus.done,
    };
  }

  /// El título de un paso: el de su capacidad en el workflow, o el del nodo
  /// si el workflow ya no lo tiene. Vacío para la conversación suelta.
  static String stepTitleOf(Workflow? workflow, String nodeId, WorkNode? node) {
    if (nodeId.isEmpty) return '';
    final title = nodeTitleFor(workflow, nodeId);
    final nodeTitle = node?.title ?? '';
    return title == nodeId && nodeTitle.isNotEmpty ? nodeTitle : title;
  }

  ThreadAgentBadge? _badgeOf(
    List<AgentProfile> profiles,
    String? profileId,
    List<String> memberIds,
  ) {
    final profile = _profileById(profiles, profileId);
    return profile == null ? null : _activity.badgeOf(profile, memberIds);
  }

  /// Una fila por agente que gastó, de más a menos, y una de subagentes si
  /// hubo. La parte de cada uno es de los tokens de la sesión; si ningún
  /// turno los reportó, del tiempo.
  List<AgentUsageRow> _usageRowsOf(
    Session session,
    List<AgentProfile> allProfiles,
    List<String> memberIds,
    DateTime now,
  ) {
    final usage = session.usage;
    final measured = [
      for (final profileId in {
        ...usage.byProfileId.keys,
        ...usage.cumulativeByProfileId.keys,
      })
        (
          profileId: profileId,
          tokens:
              usage.byProfileId[profileId]?.tokens.totalTokens ??
              usage.cumulativeByProfileId[profileId]?.totalTokens ??
              0,
          durationMs: usage.byProfileId[profileId]?.durationMs ?? 0,
        ),
    ];
    final subagentMs = session.subagents.fold(
      0,
      (sum, subagent) =>
          sum +
          (subagent.finishedAt ?? now)
              .difference(subagent.startedAt)
              .inMilliseconds,
    );
    final totalTokens = measured.fold(0, (sum, row) => sum + row.tokens);
    final totalMs =
        measured.fold(0, (sum, row) => sum + row.durationMs) + subagentMs;
    double shareOf(int tokens, int durationMs) =>
        switch ((totalTokens, totalMs)) {
          (> 0, _) => tokens / totalTokens,
          (_, > 0) => durationMs / totalMs,
          _ => 0,
        };

    return [
      ...[
        for (final row in measured)
          AgentUsageRow(
            profileId: row.profileId,
            label:
                _profileById(allProfiles, row.profileId)?.name ?? row.profileId,
            share: shareOf(row.tokens, row.durationMs),
            durationMs: row.durationMs,
            tokens: row.tokens,
            paletteIndex: authorPaletteIndex(row.profileId, memberIds),
          ),
      ]..sort((a, b) => b.share.compareTo(a.share)),
      if (session.subagents.isNotEmpty)
        AgentUsageRow(
          label: '',
          share: shareOf(0, subagentMs),
          durationMs: subagentMs,
          tokens: 0,
          isSubagents: true,
        ),
    ];
  }

  static AgentProfile? _profileById(List<AgentProfile> profiles, String? id) {
    if (id == null) return null;
    return profiles.where((profile) => profile.id == id).firstOrNull;
  }

  /// El turno en vivo y las tarjetas que esperan al usuario.
  SessionChannelView channelOf(
    Session? session,
    List<AgentProfile> members, {
    required String unknownAuthor,
  }) {
    if (session == null) return const SessionChannelView();
    final running = session.isRunning;
    final permission = session.pendingPermission;
    final decision = session.pendingDecisions.firstOrNull;
    final turn = running && !session.waitingForUser && permission == null
        ? session.liveTurn
        : null;

    return SessionChannelView(
      running: running,
      liveTurn: turn == null ? null : _liveTurnOf(session.id, turn, members),
      decision: decision,
      decisionHandle: decision == null
          ? null
          : _profileById(members, decision.profileId)?.name ?? unknownAuthor,
      decisionBadge: _memberBadgeOf(
        _profileById(members, decision?.profileId),
        [for (final member in members) member.id],
      ),
      permission: permission,
      showPlanBanner:
          permission == null &&
          !session.waitingForUser &&
          session.planAwaitingDecision,
      finding: running
          ? null
          : session.resolutionCase?.findings
                .where(
                  (finding) =>
                      finding.status != ResolutionFindingStatus.resolved,
                )
                .firstOrNull,
    );
  }

  SessionLiveTurnView? _liveTurnOf(
    String sessionId,
    SessionLiveTurn turn,
    List<AgentProfile> members,
  ) {
    final index = members.indexWhere((member) => member.id == turn.profileId);
    if (index < 0) return null;
    final reasoning = turn.reasoning;
    final activity = turn.activity?.label;
    return SessionLiveTurnView(
      clockKey: '$sessionId:${turn.profileId}',
      memberIndex: index,
      name: members[index].name,
      phase: turn.phase,
      awaitingOutput: turn.awaitingOutput,
      activity: activity == null || activity.isEmpty ? null : activity,
      reasoning: reasoning == null || reasoning.isEmpty ? null : reasoning,
    );
  }

  /// La tarjeta de cierre de [session], si terminó: verde lista para
  /// revisar, roja si se frenó. Null mientras corre o si no cerró nada.
  /// El último cierre armado, por la vista de la que salió: misma vista
  /// (ya cacheada) y mismo proyecto, mismo cierre.
  ({SessionTimelineView view, Project project, SessionClosingSummary? summary})?
  _lastClosing;

  SessionClosingSummary? closingOf({
    required Project project,
    required Session session,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required SessionTimelineView view,
  }) {
    if (_lastClosing case final last?
        when identical(last.view, view) && identical(last.project, project)) {
      return last.summary;
    }
    final summary = _closing.summaryOf(
      session: session,
      project: project,
      workflow: workflow,
      members: members,
      timeline: view.timeline,
      durationMs: view.durationMs,
    );
    _lastClosing = (view: view, project: project, summary: summary);
    return summary;
  }

  SessionHeaderView headerOf(Project project, Session? session) {
    if (session == null) {
      return SessionHeaderView(
        subtitle: project.purpose.isEmpty ? null : project.purpose,
      );
    }
    final ratio = session.contextUsageRatio;
    final used = session.usage.latestContextUsedTokens;
    final total = session.usage.latestContextWindowTokens;
    final measured = used > 0 && total > 0;
    return SessionHeaderView(
      subtitle: session.title,
      contextPercent: ratio == null ? null : (ratio * 100).round(),
      contextUsed: measured ? _thousands(used) : null,
      contextTotal: measured ? _thousands(total) : null,
      pullRequest: _pullRequestOf(session),
    );
  }

  /// Se lee de los mensajes y no de un campo propio: el PR lo abre un agente
  /// con `gh` en su turno, y el hilo es donde queda dicho. Guardarlo aparte
  /// sería un segundo lugar donde puede quedar viejo.
  ({int number, String url})? _pullRequestOf(Session session) {
    for (final message in session.messages.reversed) {
      final pr = lastPullRequestIn(message.text);
      if (pr != null) return pr;
    }
    return null;
  }

  static String _thousands(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  SessionComposerView composerOf(Session? session) {
    if (session == null) {
      return const SessionComposerView(
        running: false,
        placeholder: SessionComposerPlaceholder.createSession,
        hint: SessionComposerHint.createdByButton,
      );
    }
    final started = session.messages.any(
      (message) => message.role == ChatRole.assistant,
    );
    return SessionComposerView(
      running: session.isRunning,
      placeholder: switch ((session.planMode, started)) {
        (true, _) => SessionComposerPlaceholder.askForPlan,
        (false, false) => SessionComposerPlaceholder.firstPrompt,
        (false, true) => SessionComposerPlaceholder.message,
      },
      hint: started
          ? SessionComposerHint.activeStep
          : SessionComposerHint.preflight,
    );
  }

  SessionWorkflowChipView workflowChipOf(Session session, Workflow? workflow) {
    final isAuto = session.workflowId == kAutoWorkflowId;
    final canChange = session.messages.isEmpty || isAuto;
    // En automático no hay workflow que resolver todavía, y eso NO es un
    // error: es el estado normal de una sesión que espera su evaluación.
    final missing = workflow == null && !isAuto;
    return SessionWorkflowChipView(
      visible: canChange || missing,
      canChange: canChange,
      missing: missing,
      isAuto: isAuto,
      name: workflow?.name,
    );
  }
}

mixin SessionThreadService {
  static final ReactiveNotifier<SessionThreadViewModel> instance =
      ReactiveNotifier<SessionThreadViewModel>(SessionThreadViewModel.new);
}
