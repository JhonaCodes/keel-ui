import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/permission_request.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/resolution_finding.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_core/modules/projects/model/session_live_turn.dart';
import 'package:keel_core/modules/projects/model/session_subagent.dart';
import 'package:keel_core/modules/projects/model/thread_entry.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/modules/workflows/model/workflow_evaluation.dart';
import 'package:keel_core/shared/shared.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';

/// Una línea del hilo de una sesión, lista para dibujar.
sealed class SessionThreadItem {
  const SessionThreadItem();
}

/// Donde el trabajo cambió de manos: «back to the owner».
class SessionThreadHandoff extends SessionThreadItem {
  const SessionThreadHandoff(this.label);

  final String label;
}

/// Un subagente, intercalado por hora de arranque.
class SessionThreadSubagent extends SessionThreadItem {
  const SessionThreadSubagent({
    required this.subagent,
    required this.parentHandle,
  });

  final SessionSubagent subagent;
  final String parentHandle;
}

/// Un mensaje, con su autor y su paso ya resueltos.
class SessionThreadMessage extends SessionThreadItem {
  const SessionThreadMessage({
    required this.message,
    required this.author,
    required this.askedBy,
    required this.memberIndex,
    required this.askedByIndex,
    this.nodeId,
    this.nodeTitle,
    this.canRetry = false,
  });

  final ChatMessage message;

  /// Contra todos los perfiles registrados y no solo los miembros: un
  /// mensaje sigue nombrando a su autor aunque lo hayan sacado del proyecto.
  final AgentProfile? author;
  final AgentProfile? askedBy;
  final int memberIndex;
  final int askedByIndex;
  final String? nodeId;

  /// El título de la capacidad, no el id crudo: «Auditar», no «code-audit».
  final String? nodeTitle;

  /// Un error del motor sobre un nodo, con la sesión parada y el caso
  /// abierto: se puede reintentar el paso desde el hilo.
  final bool canRetry;
}

/// El hilo entero de una sesión.
class SessionThread {
  const SessionThread({
    required this.items,
    required this.nodes,
    required this.filter,
  });

  /// Del más nuevo al más viejo, como los pide la lista invertida.
  final List<SessionThreadItem> items;

  /// Los pasos que aparecen en el hilo, para filtrar por paso.
  final List<({String id, String title})> nodes;
  final ThreadFilter filter;
}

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

/// Los filtros del hilo, por sesión.
class SessionThreadState {
  const SessionThreadState({this.filters = const {}});

  final Map<String, ThreadFilter> filters;

  ThreadFilter filterOf(String sessionId) =>
      filters[sessionId] ?? const ThreadFilter();

  SessionThreadState withFilter(String sessionId, ThreadFilter filter) =>
      SessionThreadState(filters: {...filters, sessionId: filter});
}

/// Todo lo que el canal de una sesión necesita resuelto para dibujarse: el
/// hilo armado y filtrado, quién habla y en qué paso, el turno en vivo, las
/// tarjetas pendientes, el encabezado y el compositor. Los widgets solo
/// dibujan lo que esto les da.
class SessionThreadViewModel extends ViewModel<SessionThreadState> {
  SessionThreadViewModel() : super(const SessionThreadState());

  @override
  void init() {}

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

  /// El hilo de [session], filtrado como lo dejó el usuario.
  SessionThread threadOf({
    required Session session,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required List<AgentProfile> allProfiles,
    required ThreadLabels labels,
    required String unknownAuthor,
  }) {
    final filter = data.filterOf(session.id);
    final entries = buildThreadEntries(
      messages: session.messages,
      workflow: workflow,
      subagents: session.subagents,
      filter: filter,
      labels: labels,
    );
    final memberIds = [for (final member in members) member.id];
    final retryable =
        !session.isRunning &&
        session.resolutionCase != null &&
        session.resolutionCase!.status != ResolutionCaseStatus.completed;
    final nodeIds = <String>{
      for (final message in session.messages)
        if (message.workNodeId case final nodeId?) nodeId,
    };

    return SessionThread(
      filter: filter,
      nodes: [
        for (final nodeId in nodeIds)
          (id: nodeId, title: nodeTitleFor(workflow, nodeId)),
      ],
      items: [
        for (final entry in entries.reversed)
          switch (entry) {
            ThreadHandoff(label: final label) => SessionThreadHandoff(label),
            ThreadSubagent(subagent: final subagent) => SessionThreadSubagent(
              subagent: subagent,
              parentHandle:
                  _profileById(allProfiles, subagent.parentProfileId)?.name ??
                  unknownAuthor,
            ),
            ThreadMessage(message: final message) => _messageItem(
              message: message,
              workflow: workflow,
              memberIds: memberIds,
              allProfiles: allProfiles,
              retryable: retryable,
            ),
          },
      ],
    );
  }

  SessionThreadMessage _messageItem({
    required ChatMessage message,
    required Workflow? workflow,
    required List<String> memberIds,
    required List<AgentProfile> allProfiles,
    required bool retryable,
  }) {
    final author = _profileById(allProfiles, message.authorProfileId);
    final askedBy = _profileById(allProfiles, message.consultOfProfileId);
    final nodeId = message.workNodeId;
    return SessionThreadMessage(
      message: message,
      author: author,
      askedBy: askedBy,
      memberIndex: author == null
          ? 0
          : authorPaletteIndex(author.id, memberIds),
      askedByIndex: askedBy == null
          ? 0
          : authorPaletteIndex(askedBy.id, memberIds),
      nodeId: nodeId,
      nodeTitle: nodeId == null ? null : nodeTitleFor(workflow, nodeId),
      canRetry:
          retryable &&
          nodeId != null &&
          (message.role == ChatRole.error || message.role == ChatRole.blocked),
    );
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
