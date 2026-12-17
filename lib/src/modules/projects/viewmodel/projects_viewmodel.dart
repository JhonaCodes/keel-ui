import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_plan_item.dart';
import 'package:keel_core/modules/projects/model/session_queued_message.dart';
import 'package:keel_core/modules/projects/model/session_tab.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/modules/requirements/model/internal_requirement.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/modules/projects/model/migration_coverage.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/resolution_finding.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/service/resolution_engine.dart'
    show kLegacyCapabilityIds;
import 'package:keel_core/shared/validation_l10n.dart';
import 'package:keel_ui/src/modules/projects/model/flow_progress.dart';
import 'package:keel_ui/src/modules/knowledge/viewmodel/knowledge_viewmodel.dart';
import 'package:keel_ui/src/modules/rules/viewmodel/rules_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';

/// El título con el que nace una sesión. Vale como marca de "todavía no
/// tiene nombre propio": mientras siga siendo este, el primer pedido la
/// renombra sola.
const kDefaultSessionTitle = 'Sesión nueva';

/// Mirror delgado de [ProjectsStore] (keel_core): toda la lógica real
/// vive ahí.
class ProjectsViewModel extends StoreMirrorViewModel<ProjectsState> {
  ProjectsViewModel() : super(ProjectsStore.instance);

  Future<void> get ready => ProjectsStore.instance.ready;

  // ── estáticas puras, llamadas directo desde afuera ───────────────────

  static Session? openFormatSessionOf(Project project) =>
      ProjectsStore.openFormatSessionOf(project);

  static List<Project> repairWorkflowReferences(
    List<Project> projects,
    Set<String> existingWorkflowIds,
  ) => ProjectsStore.repairWorkflowReferences(projects, existingWorkflowIds);

  static Session revivedSession(
    Session session,
    Project project,
    String formatWorkflowId,
  ) => ProjectsStore.revivedSession(session, project, formatWorkflowId);

  // ── el resto, forward 1:1 a ProjectsStore ────────────────────────────

  Future<String?> activateWorkflowCapability(
    String projectId,
    String sessionId,
    String capabilityId,
  ) => ProjectsStore.instance.activateWorkflowCapability(
    projectId,
    sessionId,
    capabilityId,
  );

  void addAgentToSession(
    String projectId,
    String sessionId,
    String profileId,
  ) =>
      ProjectsStore.instance.addAgentToSession(projectId, sessionId, profileId);

  void addKnowledgeBase(String projectId, String baseName) =>
      ProjectsStore.instance.addKnowledgeBase(projectId, baseName);

  void addRule(String projectId, String ruleName) =>
      ProjectsStore.instance.addRule(projectId, ruleName);

  Future<void> answerInRequirementThread({
    required InternalRequirement requirement,
    required AgentProfile member,
    required Project memberProject,
    required bool asTarget,
    required String question,
    bool planMode = false,
  }) => ProjectsStore.instance.answerInRequirementThread(
    requirement: requirement,
    member: member,
    memberProject: memberProject,
    asTarget: asTarget,
    question: question,
    planMode: planMode,
  );

  Future<String?> answerSessionDecision(
    String projectId,
    String sessionId,
    String decisionId, {
    String answer = '',
    bool? approve,
    String scope = 'once',
  }) => ProjectsStore.instance.answerSessionDecision(
    projectId,
    sessionId,
    decisionId,
    answer: answer,
    approve: approve,
    scope: scope,
  );

  Future<String?> approveWorkflowCapability(
    String projectId,
    String sessionId,
    String capabilityId,
  ) => ProjectsStore.instance.approveWorkflowCapability(
    projectId,
    sessionId,
    capabilityId,
  );

  Future<void> askAboutLine(
    String projectId, {
    required String profileId,
    required String filePath,
    required int lineNumber,
    required String lineContent,
    required String question,
  }) => ProjectsStore.instance.askAboutLine(
    projectId,
    profileId: profileId,
    filePath: filePath,
    lineNumber: lineNumber,
    lineContent: lineContent,
    question: question,
  );

  Future<String> askProject({
    required String toProjectName,
    required String question,
  }) => ProjectsStore.instance.askProject(
    toProjectName: toProjectName,
    question: question,
  );

  Future<String> askUser({
    required String projectId,
    required String sessionId,
    required String profileId,
    required String question,
    List<String> options = const [],
  }) => ProjectsStore.instance.askUser(
    projectId: projectId,
    sessionId: sessionId,
    profileId: profileId,
    question: question,
    options: options,
  );

  bool canSteerSession(String sessionId) =>
      ProjectsStore.instance.canSteerSession(sessionId);

  List<Workflow> choosableWorkflowsOf(Project project) =>
      ProjectsStore.instance.choosableWorkflowsOf(project);

  void clearMemberTuning(String projectId, String profileId) =>
      ProjectsStore.instance.clearMemberTuning(projectId, profileId);

  void closeSession(String projectId, String sessionId) =>
      ProjectsStore.instance.closeSession(projectId, sessionId);

  List<String> completePlanItems(
    String projectId,
    String sessionId, {
    required List<String> items,
    String? byProfileId,
  }) => ProjectsStore.instance.completePlanItems(
    projectId,
    sessionId,
    items: items,
    byProfileId: byProfileId,
  );

  String? createProject({
    required String name,
    required String purpose,
    required String workingDirectory,
    required List<String> profileIds,
    required List<String> workflowIds,
    required List<String> ruleNames,
    List<String> hookNames = const [],
    required List<String> knowledgeBaseNames,
    bool maintained = true,
  }) => ProjectsStore.instance.createProject(
    name: name,
    purpose: purpose,
    workingDirectory: workingDirectory,
    profileIds: profileIds,
    workflowIds: workflowIds,
    ruleNames: ruleNames,
    hookNames: hookNames,
    knowledgeBaseNames: knowledgeBaseNames,
    maintained: maintained,
  );

  void createSession(String projectId, {String? workflowId}) =>
      ProjectsStore.instance.createSession(projectId, workflowId: workflowId);

  Future<({bool allow, String reason})> decideToolUse({
    required String projectId,
    required String sessionId,
    required String profileId,
    required String toolName,
    required String toolInput,
  }) => ProjectsStore.instance.decideToolUse(
    projectId: projectId,
    sessionId: sessionId,
    profileId: profileId,
    toolName: toolName,
    toolInput: toolInput,
  );

  Workflow? defaultWorkflowOf(Project project) =>
      ProjectsStore.instance.defaultWorkflowOf(project);

  void deleteProject(String id) => ProjectsStore.instance.deleteProject(id);

  int detachHook(String hookName) =>
      ProjectsStore.instance.detachHook(hookName);

  int detachWorkflow(String workflowId) =>
      ProjectsStore.instance.detachWorkflow(workflowId);

  void discardPlanItem(String projectId, String sessionId, String itemId) =>
      ProjectsStore.instance.discardPlanItem(projectId, sessionId, itemId);

  void dismissSessionPermission(String projectId, String sessionId) =>
      ProjectsStore.instance.dismissSessionPermission(projectId, sessionId);

  Future<void> editQueuedSessionMessage(
    String projectId,
    String sessionId,
    String messageId,
    String text,
  ) => ProjectsStore.instance.editQueuedSessionMessage(
    projectId,
    sessionId,
    messageId,
    text,
  );

  Future<void> holdQueuedSessionMessage(
    String projectId,
    String sessionId,
    String messageId,
  ) => ProjectsStore.instance.holdQueuedSessionMessage(
    projectId,
    sessionId,
    messageId,
  );

  Future<void> implementSessionPlan(String projectId, String sessionId) =>
      ProjectsStore.instance.implementSessionPlan(projectId, sessionId);

  bool isSessionStopped(String sessionId) =>
      ProjectsStore.instance.isSessionStopped(sessionId);

  void keepPlanningSession(String projectId, String sessionId) =>
      ProjectsStore.instance.keepPlanningSession(projectId, sessionId);

  List<AgentProfile> membersOf(Project project, {Session? session}) =>
      ProjectsStore.instance.membersOf(project, session: session);

  int nodeCountFor(Project project) =>
      ProjectsStore.instance.nodeCountFor(project);

  int nodeCountOf(Session session) =>
      ProjectsStore.instance.nodeCountOf(session);

  List<SessionPlanItem> planOf(String projectId, String sessionId) =>
      ProjectsStore.instance.planOf(projectId, sessionId);

  Future<String?> queueSessionMessage(
    String projectId,
    String sessionId,
    String text, {
    List<String> imagePaths = const [],
    bool viaKeelAi = false,
    SessionQueuedDelivery delivery = SessionQueuedDelivery.standby,
  }) => ProjectsStore.instance.queueSessionMessage(
    projectId,
    sessionId,
    text,
    imagePaths: imagePaths,
    viaKeelAi: viaKeelAi,
    delivery: delivery,
  );

  ({int percent, bool ok}) radarBadgeFor(Project project) =>
      ProjectsStore.instance.radarBadgeFor(project);

  Future<void> recordManualEdit(
    String projectId, {
    required String profileId,
    required String filePath,
  }) => ProjectsStore.instance.recordManualEdit(
    projectId,
    profileId: profileId,
    filePath: filePath,
  );

  void removeAgentFromSession(
    String projectId,
    String sessionId,
    String profileId,
  ) => ProjectsStore.instance.removeAgentFromSession(
    projectId,
    sessionId,
    profileId,
  );

  void removeKnowledgeBase(String projectId, String baseName) =>
      ProjectsStore.instance.removeKnowledgeBase(projectId, baseName);

  void removePlanItem(String projectId, String sessionId, String itemId) =>
      ProjectsStore.instance.removePlanItem(projectId, sessionId, itemId);

  Future<void> removeQueuedSessionMessage(
    String projectId,
    String sessionId,
    String messageId,
  ) => ProjectsStore.instance.removeQueuedSessionMessage(
    projectId,
    sessionId,
    messageId,
  );

  void removeRule(String projectId, String ruleName) =>
      ProjectsStore.instance.removeRule(projectId, ruleName);

  void renameHook(String from, String to) =>
      ProjectsStore.instance.renameHook(from, to);

  String? renameProject(String id, String name) =>
      ProjectsStore.instance.renameProject(id, name);

  void renameSession(String projectId, String sessionId, String title) =>
      ProjectsStore.instance.renameSession(projectId, sessionId, title);

  Future<void> replyInSession(
    String projectId,
    String sessionId,
    String text,
  ) => ProjectsStore.instance.replyInSession(projectId, sessionId, text);

  Future<void> respondToSessionPermission(
    String projectId,
    String sessionId, {
    required bool grant,
  }) => ProjectsStore.instance.respondToSessionPermission(
    projectId,
    sessionId,
    grant: grant,
  );

  Future<void> resumeWorkflow(String projectId, String sessionId) =>
      ProjectsStore.instance.resumeWorkflow(projectId, sessionId);

  Future<String?> retryWorkNode(
    String projectId,
    String sessionId,
    String nodeId,
  ) => ProjectsStore.instance.retryWorkNode(projectId, sessionId, nodeId);

  void selectProject(String id) => ProjectsStore.instance.selectProject(id);

  void clearSelectedProject() => ProjectsStore.instance.clearSelectedProject();

  void selectSession(String projectId, String sessionId) =>
      ProjectsStore.instance.selectSession(projectId, sessionId);

  Future<void> sendQueuedSessionMessageAfterTurn(
    String projectId,
    String sessionId,
    String messageId,
  ) => ProjectsStore.instance.sendQueuedSessionMessageAfterTurn(
    projectId,
    sessionId,
    messageId,
  );

  Future<void> sendQueuedSessionMessageNow(
    String projectId,
    String sessionId,
    String messageId,
  ) => ProjectsStore.instance.sendQueuedSessionMessageNow(
    projectId,
    sessionId,
    messageId,
  );

  Future<void> sendToChannel(
    String projectId,
    String text, {
    List<String> imagePaths = const [],
  }) => ProjectsStore.instance.sendToChannel(
    projectId,
    text,
    imagePaths: imagePaths,
  );

  bool sessionUsesE2e(Session session) =>
      ProjectsStore.instance.sessionUsesE2e(session);

  void setActiveWorkflow(String projectId, String workflowId) =>
      ProjectsStore.instance.setActiveWorkflow(projectId, workflowId);

  void setMemberTuning(
    String projectId,
    String profileId, {
    AgentProvider? provider,
    String? model,
    String? effort,
    List<AgentEngine>? fallbackEngines,
    bool inheritFallbackEngines = false,
  }) => ProjectsStore.instance.setMemberTuning(
    projectId,
    profileId,
    provider: provider,
    model: model,
    effort: effort,
    fallbackEngines: fallbackEngines,
    inheritFallbackEngines: inheritFallbackEngines,
  );

  void setProjectWorkingDirectory(String id, String path) =>
      ProjectsStore.instance.setProjectWorkingDirectory(id, path);

  void setSessionPlan(
    String projectId,
    String sessionId,
    List<PlanEntry> entries, {
    String logicMermaid = '',
  }) => ProjectsStore.instance.setSessionPlan(
    projectId,
    sessionId,
    entries,
    logicMermaid: logicMermaid,
  );

  void setSessionPlanMode(String projectId, String sessionId, bool enabled) =>
      ProjectsStore.instance.setSessionPlanMode(projectId, sessionId, enabled);

  bool setSessionWorkflow(String projectId, String sessionId, String id) =>
      ProjectsStore.instance.setSessionWorkflow(projectId, sessionId, id);

  void setTab(String projectId, SessionTab tab) =>
      ProjectsStore.instance.setTab(projectId, tab);

  bool setWorkflowNodeAssignment(
    String projectId,
    String workflowId,
    String nodeId,
    String? profileId,
  ) => ProjectsStore.instance.setWorkflowNodeAssignment(
    projectId,
    workflowId,
    nodeId,
    profileId,
  );

  /// The engines step [nodeId] of [workflowId] runs on in this project, in
  /// order; an empty list drops them and the step goes back to the member's.
  String? setWorkflowNodeEngines(
    String projectId,
    String workflowId,
    String nodeId,
    List<AgentEngine> engines,
  ) => ProjectsStore.instance.setWorkflowNodeEngines(
    projectId,
    workflowId,
    nodeId,
    engines,
  );

  /// Whether the step keeps a chain of its own instead of the member's.
  bool hasStepEngines(Project project, String workflowId, String nodeId) =>
      project.workflowNodeEngines[workflowId]?[nodeId]?.isNotEmpty ?? false;

  /// The engines [member] runs a turn on in [project], in the order they are
  /// tried: the step's own when [workflowId]/[nodeId] has them.
  List<AgentEngine> engineChainOf(
    Project project,
    AgentProfile member, {
    String? workflowId,
    String? nodeId,
  }) => [
    for (final running in project.engineChain(
      member,
      workflowId: workflowId,
      nodeId: nodeId,
    ))
      running.primaryEngine,
  ];

  void showProjectState(String projectId) =>
      ProjectsStore.instance.showProjectState(projectId);

  String? startRequirementSession({
    required String projectId,
    required String sessionTitle,
    required String request,
    String? workflowId,
  }) => ProjectsStore.instance.startRequirementSession(
    projectId: projectId,
    sessionTitle: sessionTitle,
    request: request,
    workflowId: workflowId,
  );

  String? startRoadmapFormatSession(String projectId) =>
      ProjectsStore.instance.startRoadmapFormatSession(projectId);

  void stopSession(
    String projectId,
    String sessionId, {
    bool interrupting = false,
  }) => ProjectsStore.instance.stopSession(
    projectId,
    sessionId,
    interrupting: interrupting,
  );

  SessionTab tabOf(String projectId) => ProjectsStore.instance.tabOf(projectId);

  void togglePlanItem(String projectId, String sessionId, String itemId) =>
      ProjectsStore.instance.togglePlanItem(projectId, sessionId, itemId);

  String? updateProject(
    String id, {
    required String name,
    required String purpose,
    required String workingDirectory,
    required List<String> profileIds,
    required List<String> workflowIds,
    required List<String> ruleNames,
    List<String> hookNames = const [],
    required List<String> knowledgeBaseNames,
    bool maintained = true,
  }) => ProjectsStore.instance.updateProject(
    id,
    name: name,
    purpose: purpose,
    workingDirectory: workingDirectory,
    profileIds: profileIds,
    workflowIds: workflowIds,
    ruleNames: ruleNames,
    hookNames: hookNames,
    knowledgeBaseNames: knowledgeBaseNames,
    maintained: maintained,
  );

  Workflow? workflowOf(Session session) =>
      ProjectsStore.instance.workflowOf(session);

  /// Todo lo que el panel del flujo muestra para [session], ya resuelto
  /// contra el grafo del caso: estado de cada paso, dueño, modelo con el que
  /// corre, fallas, requisitos y el resumen de arriba. La vista solo dibuja.
  ///
  /// [l10n] titula las capacidades por defecto de un workflow sin
  /// capacidades propias.
  FlowProgress flowProgressOf(
    Project project,
    Session? session,
    Workflow workflow,
    List<AgentProfile> members, {
    required ValidationL10n l10n,
  }) {
    final resolution = session?.resolutionCase;
    final nodes = resolution?.nodes ?? const <WorkNode>[];
    final capabilities = workflow.capabilities.isEmpty
        ? defaultWorkflowCapabilities(
            workflow.kind,
            workflow.policy.resolutionRole,
            l10n: l10n,
          )
        : workflow.capabilities;

    WorkNode? nodeOf(String capabilityId) =>
        nodes.where((node) => node.id == capabilityId).firstOrNull ??
        switch (kLegacyCapabilityIds[capabilityId]) {
          final String legacy =>
            nodes.where((node) => node.id == legacy).firstOrNull,
          null => null,
        };

    AgentProfile? ownerOf(WorkflowCapability capability) {
      final node = nodeOf(capability.id);
      final assigned = node?.ownerProfileId ?? '';
      final profileId = assigned.isNotEmpty
          ? assigned
          : project.assignedProfileId(workflow.id, capability.id);
      final exact = members
          .where((member) => member.id == profileId)
          .firstOrNull;
      return exact ??
          memberForRole(members, node?.ownerRole ?? capability.role);
    }

    FlowStepState stateOf(WorkflowCapability capability) {
      final node = nodeOf(capability.id);
      if (node == null) {
        if (capability.activation != WorkflowCapabilityActivation.optional) {
          return FlowStepState.pending;
        }
        return resolution?.status == ResolutionCaseStatus.completed
            ? FlowStepState.notRequired
            : FlowStepState.available;
      }
      return switch (node.status) {
        WorkNodeStatus.done => FlowStepState.done,
        WorkNodeStatus.running => FlowStepState.current,
        WorkNodeStatus.pending => FlowStepState.pending,
        WorkNodeStatus.paused ||
        WorkNodeStatus.blocked => FlowStepState.blocked,
      };
    }

    List<String> consultedIn(String nodeId) => {
      for (final message in session?.messages ?? const [])
        if (message.workNodeId == nodeId && message.consultOfProfileId != null)
          ?members
              .where((member) => member.id == message.authorProfileId)
              .firstOrNull
              ?.name,
    }.toList();

    List<String> gatesOf(String capabilityId) => [
      for (final gate in workflow.policy.qualityGates)
        if ((gate == WorkflowQualityGate.analysis &&
                (capabilityId == 'planner' || capabilityId == 'triage')) ||
            (gate != WorkflowQualityGate.analysis &&
                capabilityId == 'verification'))
          gate.name,
    ];

    final coverage = resolution?.coverage ?? const [];
    final steps = [
      for (final (index, capability) in capabilities.indexed)
        _flowStep(
          project: project,
          workflowId: workflow.id,
          capability: capability,
          node: nodeOf(capability.id),
          state: stateOf(capability),
          owner: ownerOf(capability),
          consultedNames: consultedIn(capability.id),
          findings: [
            ...?resolution?.findings.where(
              (finding) => finding.affectedNodeId == capability.id,
            ),
          ],
          gates: gatesOf(capability.id),
          coverageResolved: capability.id == 'impact'
              ? coverage
                    .where(
                      (entry) =>
                          entry.status != MigrationCoverageStatus.pending,
                    )
                    .length
              : 0,
          coverageTotal: capability.id == 'impact' ? coverage.length : 0,
          isLast: index == capabilities.length - 1,
        ),
    ];

    final preflight = resolution?.preflight;
    final engines = {
      for (final step in steps)
        for (final engine in step.engines) engine.provider,
    };
    return FlowProgress(
      steps: steps,
      phase: _flowPhaseOf(session),
      costUsd: session?.usage.reportedCostUsd ?? 0,
      audits: resolution?.reviewCycleCount ?? 0,
      recoveries: resolution?.findings.length ?? 0,
      skills: [
        for (final skill in {
          ...workflow.skillNames,
          ...workflow.policy.requiredSkillNames,
        })
          FlowRequirement(
            name: skill,
            required: true,
            missing: preflight?.missingSkills.contains(skill) ?? false,
            removable: false,
          ),
      ],
      knowledge: [
        for (final base in {
          ...workflow.policy.requiredKnowledgeBaseNames,
          ...project.knowledgeBaseNames,
        })
          FlowRequirement(
            name: base,
            required: workflow.policy.requiredKnowledgeBaseNames.contains(base),
            missing: preflight?.missingKnowledge.contains(base) ?? false,
            removable: project.knowledgeBaseNames.contains(base),
          ),
      ],
      rules: [
        for (final rule in {
          ...workflow.policy.requiredRuleNames,
          ...project.ruleNames,
        })
          FlowRequirement(
            name: rule,
            required: workflow.policy.requiredRuleNames.contains(rule),
            missing: preflight?.missingRules.contains(rule) ?? false,
            removable: project.ruleNames.contains(rule),
          ),
      ],
      credentialProviders: {
        ...engines.where((provider) => provider.requiresApiKey),
        for (final secret in preflight?.missingSecrets ?? const <String>[])
          ...AgentProvider.values.where(
            (provider) => provider.secretName == secret,
          ),
      }.toList(),
      preflightError:
          preflight != null && preflight.performed && !preflight.ready
          ? preflight.errorSummary
          : '',
    );
  }

  /// Los roles de los miembros, sin repetir y ordenados: las opciones para
  /// cambiar el rol por defecto de un paso.
  List<String> sharedRolesOf(List<AgentProfile> members) => {
    for (final member in members)
      if (member.role.trim().isNotEmpty) member.role.trim(),
  }.toList()..sort();

  /// Las reglas del catálogo que [project] todavía no tiene.
  List<String> rulesMissingFrom(Project project) => [
    for (final rule in RulesService.instance.notifier.data.rules)
      if (!project.ruleNames.contains(rule.name)) rule.name,
  ];

  /// Las bases de conocimiento que [project] todavía no tiene.
  List<String> knowledgeMissingFrom(Project project) => [
    for (final base in KnowledgeService.instance.notifier.data.bases)
      if (!project.knowledgeBaseNames.contains(base.name)) base.name,
  ];

  /// Cambia el rol por defecto de un paso en el workflow compartido.
  void setCapabilityRole(
    Workflow workflow,
    FlowProgress progress,
    String capabilityId,
    String role,
  ) {
    WorkflowsService.instance.notifier.updateWorkflow(
      workflow.id,
      name: workflow.name,
      whenToApply: workflow.whenToApply,
      capabilities: [
        for (final step in progress.steps)
          step.capability.id == capabilityId
              ? step.capability.copyWith(role: role)
              : step.capability,
      ],
    );
  }

  FlowStep _flowStep({
    required Project project,
    required String workflowId,
    required WorkflowCapability capability,
    required WorkNode? node,
    required FlowStepState state,
    required AgentProfile? owner,
    required List<String> consultedNames,
    required List<ResolutionFinding> findings,
    required List<String> gates,
    required int coverageResolved,
    required int coverageTotal,
    required bool isLast,
  }) {
    final status = node?.status;
    final canEdit =
        status != WorkNodeStatus.running && status != WorkNodeStatus.done;
    return FlowStep(
      capability: capability,
      nodeKind: node == null || node.title.isNotEmpty ? null : node.kind,
      state: state,
      owner: owner,
      engines: switch (owner) {
        final member? => project.engineChain(
          member,
          workflowId: workflowId,
          nodeId: capability.id,
        ),
        null => const [],
      },
      isTuned:
          project.memberTuning.containsKey(owner?.id) ||
          hasStepEngines(project, workflowId, capability.id),
      consultedNames: consultedNames,
      findings: findings,
      gates: gates,
      coverageResolved: coverageResolved,
      coverageTotal: coverageTotal,
      canEdit: canEdit,
      canApprove:
          capability.executor == WorkflowExecutor.manualApproval &&
          status == WorkNodeStatus.paused,
      recovering: state == FlowStepState.current && findings.isNotEmpty,
      isLast: isLast,
    );
  }

  FlowPhase _flowPhaseOf(Session? session) {
    if (session == null) return FlowPhase.idle;
    if (session.resolutionCase?.status == ResolutionCaseStatus.completed) {
      return FlowPhase.finished;
    }
    if (session.pendingPermission != null ||
        session.pendingDecisions.isNotEmpty ||
        session.planAwaitingDecision) {
      return FlowPhase.waiting;
    }
    return session.isRunning ? FlowPhase.running : FlowPhase.idle;
  }

  String? workingDirectoryOf(String projectId) =>
      ProjectsStore.instance.workingDirectoryOf(projectId);
}

mixin ProjectsService {
  static final ReactiveNotifier<ProjectsViewModel> instance =
      ReactiveNotifier<ProjectsViewModel>(() => ProjectsViewModel());
}
