import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/assistant/model/assistant_window_state.dart';
import 'package:keel_ui/src/modules/assistant/service/assistant_window_bridge.dart';
import 'package:keel_ui/src/modules/dock/model/dock_signals.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// La columna derecha de la ventana: qué muestra, cuánto mide y qué
/// conversación de Keel AI tiene abierta.
///
/// Vive fuera del Navigator: abrir un panel del rail o cambiar de proyecto
/// no la toca. Solo la cambia el usuario, desde la barra de herramientas.
class DockViewModel extends ViewModel<DockState> {
  DockViewModel() : super(const DockState());

  AgentsViewModel get _agents => AgentsService.instance.notifier;

  @override
  void init() {
    // Resolver la conversación puede crear una: fuera de cualquier build.
    unawaited(_agents.ready.then((_) => _adoptKeelAiSession()));
  }

  ProjectsViewModel get _projects => ProjectsService.instance.notifier;

  /// El proyecto que se está mirando; null si lo de la izquierda no es un
  /// proyecto (un chat 1:1, un requerimiento).
  Project? get openProject =>
      WorkspaceService.instance.notifier.data.isProjectScoped
      ? _projects.data.selectedProject
      : null;

  /// Lo que Keel AI «está viendo», para el chip del compositor y la línea
  /// de contexto del mensaje. Null cuando no hay nada abierto.
  String? get contextLabel {
    final project = openProject;
    if (project != null) {
      final session = project.activeSession;
      return switch (WorkspaceService.instance.notifier.data.lens) {
        WorkspaceLens.projectState => '#${project.name} › Status',
        WorkspaceLens.boards ||
        WorkspaceLens.board => '#${project.name} › Boards',
        _ when session != null => '#${project.name} › ${session.shortTitle}',
        _ => '#${project.name}',
      };
    }
    final chat = _agents.data.selectedAgent;
    return chat == null ? null : '@${chat.name}';
  }

  /// La insignia de «Flow» en la barra.
  FlowSignal get flowSignal => switch (flowContent) {
    FlowRunning(:final needsYou?) when needsYou.kind != NeedsYouKind.question =>
      FlowSignal.needsYou,
    FlowRunning(:final session) =>
      session.isRunning ? FlowSignal.running : FlowSignal.idle,
    FlowNoSession() || FlowWithoutWorkflow() => FlowSignal.none,
  };

  /// Qué muestra la vista «Flow».
  FlowContent get flowContent {
    final project = openProject;
    final session = project?.activeSession;
    if (project == null || session == null) {
      return FlowNoSession(project: project);
    }
    final workflow = _projects.workflowOf(session);
    if (workflow == null || session.resolutionCase == null) {
      return FlowWithoutWorkflow(project: project, session: session);
    }
    return FlowRunning(
      project: project,
      session: session,
      workflow: workflow,
      members: _projects.membersOf(project, session: session),
      needsYou: _needsYouOf(session),
    );
  }

  /// Lo primero que te espera, en el mismo orden que el chat: el permiso de
  /// un turno suspendido le gana a una decisión, y la decisión a un plan.
  NeedsYou? _needsYouOf(Session session) {
    final permission = session.pendingPermission;
    if (permission != null) {
      return NeedsYou(
        kind: NeedsYouKind.turnPermission,
        text: permission.message,
      );
    }
    final decision = session.pendingDecisions.firstOrNull;
    if (decision != null) {
      return NeedsYou(
        kind: switch (decision.kind) {
          SessionDecisionKind.permission => NeedsYouKind.decisionPermission,
          SessionDecisionKind.approval => NeedsYouKind.approval,
          SessionDecisionKind.question => NeedsYouKind.question,
        },
        text: decision.title,
        decisionId: decision.id,
      );
    }
    return session.planAwaitingDecision
        ? const NeedsYou(kind: NeedsYouKind.plan, text: '')
        : null;
  }

  /// La respuesta a la tarjeta «Te necesita». [allow] decide; [wholeSession]
  /// extiende un permiso a toda la sesión.
  void answerNeedsYou(
    FlowRunning flow,
    NeedsYou pending, {
    required bool allow,
    bool wholeSession = false,
  }) {
    final projectId = flow.project.id;
    final sessionId = flow.session.id;
    switch (pending.kind) {
      case NeedsYouKind.turnPermission:
        unawaited(
          _projects.respondToSessionPermission(
            projectId,
            sessionId,
            grant: allow,
          ),
        );
      case NeedsYouKind.decisionPermission ||
          NeedsYouKind.approval ||
          NeedsYouKind.question:
        final decisionId = pending.decisionId;
        if (decisionId == null) return;
        unawaited(
          _projects.answerSessionDecision(
            projectId,
            sessionId,
            decisionId,
            approve: allow,
            scope: wholeSession ? 'session' : 'once',
          ),
        );
      case NeedsYouKind.plan when allow:
        unawaited(_projects.implementSessionPlan(projectId, sessionId));
      case NeedsYouKind.plan:
        _projects.keepPlanningSession(projectId, sessionId);
    }
  }

  /// La conversación que muestra la columna, si todavía existe.
  Agent? get keelAiAgent {
    final id = data.keelAiAgentId;
    if (id == null) return null;
    return _agents.data.agents.where((agent) => agent.id == id).firstOrNull;
  }

  /// Las conversaciones de Keel AI, de la más nueva a la más vieja, para el
  /// menú de historial.
  List<AssistantSessionSummary> get keelAiConversations {
    final profileId = AgentProfilesService.instance.notifier.data.profiles
        .where((profile) => profile.name == kKeelAiHandle)
        .firstOrNull
        ?.id;
    final sessions =
        _agents.data.agents
            .where((agent) => agent.profileId == profileId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sessions.map(AssistantSessionSummary.fromAgent).toList();
  }

  /// Cuántas respuestas de Keel AI llegaron desde la última vez que se miró.
  int get unreadKeelAiReplies {
    if (data.panel == DockPanel.keelAi) return 0;
    final replies = keelAiAgent?.assistantReplies ?? 0;
    final unread = replies - data.seenKeelAiReplies;
    return unread < 0 ? 0 : unread;
  }

  /// Un clic en un ícono de la barra: muestra esa vista, o cierra la columna
  /// si ya la mostraba (como las tool windows de Android Studio).
  void toggle(DockPanel panel) {
    show(data.panel == panel ? DockPanel.none : panel);
  }

  void show(DockPanel panel) {
    if (panel == DockPanel.keelAi) _adoptKeelAiSession();
    updateState(
      data.copyWith(
        panel: panel,
        seenKeelAiReplies: panel == DockPanel.keelAi
            ? keelAiAgent?.assistantReplies ?? 0
            : data.seenKeelAiReplies,
        // Volver a mirar Keel AI vuelve a poner el contexto que se quitó.
        withContext: panel == DockPanel.keelAi ? true : data.withContext,
      ),
    );
    if (panel == DockPanel.keelAi) _warmKeelAi();
  }

  /// ⌘L desde la sesión: muestra Keel AI y le pide el foco a su compositor.
  void focusKeelAi() {
    show(DockPanel.keelAi);
    updateState(data.copyWith(focusRequest: data.focusRequest + 1));
  }

  /// Arrastre del borde izquierdo: hacia la izquierda la columna crece.
  void resizeBy(double dragDelta) {
    final next = (data.width - dragDelta).clamp(
      DockState.minWidth,
      DockState.maxWidth,
    );
    if (next == data.width) return;
    updateState(data.copyWith(width: next));
  }

  void newKeelAiConversation() {
    final id = _agents.startNewKeelAiSession();
    if (id == null) return;
    updateState(
      data.copyWith(
        keelAiAgentId: id,
        seenKeelAiReplies: 0,
        panel: DockPanel.keelAi,
      ),
    );
    _warmKeelAi();
  }

  void selectKeelAiConversation(String agentId) {
    final picked = _agents.data.agents
        .where((agent) => agent.id == agentId)
        .firstOrNull;
    updateState(
      data.copyWith(
        keelAiAgentId: agentId,
        seenKeelAiReplies: picked?.assistantReplies ?? 0,
      ),
    );
    _warmKeelAi();
  }

  /// Deletes a Keel AI conversation. When it was the open one, the newest
  /// that remains opens (or a fresh one): the dock never points at a deleted
  /// conversation.
  void deleteKeelAiConversation(String agentId) {
    _agents.deleteAgent(agentId);
    if (agentId != data.keelAiAgentId) return;
    final next = _agents.resolveKeelAiSession();
    if (next == null) return;
    selectKeelAiConversation(next);
  }

  void setWithContext(bool value) {
    updateState(data.copyWith(withContext: value));
  }

  /// Saca Keel AI a su ventana aparte y cierra la columna.
  Future<void> popOut() async {
    updateState(data.copyWith(panel: DockPanel.none));
    await AssistantWindowBridge.instance.open();
  }

  /// Abre Keel AI con el pedido ya hecho: lo que antes abría la ventana
  /// aparte con `openAsking`.
  Future<void> ask(String request) async {
    await _agents.ready;
    show(DockPanel.keelAi);
    final agentId = data.keelAiAgentId;
    if (agentId == null) return;
    unawaited(_agents.sendMessage(agentId, request));
  }

  void _adoptKeelAiSession() {
    if (keelAiAgent != null) return;
    final id = _agents.resolveKeelAiSession();
    if (id == null) return;
    updateState(data.copyWith(keelAiAgentId: id));
  }

  void _warmKeelAi() {
    final id = data.keelAiAgentId;
    if (id != null) unawaited(_agents.warmUp(id));
  }
}

/// Las respuestas del modelo en una conversación: lo que cuenta la insignia.
extension KeelAiReplies on Agent {
  int get assistantReplies =>
      messages.where((message) => message.role == ChatRole.assistant).length;
}

mixin DockService {
  static final ReactiveNotifier<DockViewModel> instance =
      ReactiveNotifier<DockViewModel>(DockViewModel.new);
}
