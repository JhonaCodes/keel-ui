import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_plan_item.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_item_text.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_status.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_view.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_ticket_group.dart';
import 'package:keel_ui/src/modules/projects/model/plan/session_plan_state.dart';
import 'package:keel_ui/src/modules/projects/model/plan/session_plan_view.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step_item.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';

/// Los enlaces a tickets de Linear que se nombraron en una sesión, por
/// ticket, y el espacio de Linear para armar el de un ticket que solo se
/// nombró.
typedef _TicketLinks = ({Map<String, String> byKey, String linearWorkspace});

/// El plan de trabajo de una sesión como lista de tareas: una línea por
/// tarea, agrupadas por ticket, con el estado, la duración y el responsable
/// que salen del paso del flujo que la hace. Todo lo que la lista y el
/// detalle muestran se resuelve acá; los widgets solo dibujan.
///
/// Un clic en una tarea abre su detalle y NUNCA la marca: marcarla es el
/// botón «Marcar como completa» del detalle, a propósito.
class SessionPlanViewModel extends ViewModel<SessionPlanState> {
  SessionPlanViewModel() : super(const SessionPlanState());

  final _activity = ThreadActivityReader();

  /// Los enlaces a tickets que nombra cada sesión, leídos una vez por
  /// cantidad de mensajes: la lista se redibuja en cada chunk del turno.
  final _ticketLinks = <String, ({int messages, _TicketLinks links})>{};

  /// Lo que entra de lo último que dijo un agente en el detalle.
  static const _lastSaidChars = 420;

  static final _fence = RegExp(r'```[\s\S]*?(```|$)');
  static final _blankRuns = RegExp(r'\n{3,}');
  static final _linearIssue = RegExp(
    r'https://linear\.app/([\w-]+)/issue/([A-Z][A-Z0-9]+-\d+)[^\s)>\]]*',
  );
  static final _linearWorkspace = RegExp(r'https://linear\.app/([\w-]+)/');

  ProjectsViewModel get _projects => ProjectsService.instance.notifier;

  SessionThreadViewModel get _threads => SessionThreadService.instance.notifier;

  @override
  void init() {}

  /// El plan de [session] listo para dibujar.
  SessionPlanView planViewOf(Project project, Session session) {
    final workflow = _projects.workflowOf(session);
    final members = _projects.membersOf(project, session: session);
    final memberIds = [for (final member in members) member.id];
    final timeline = _threads.timelineOf(
      session: session,
      workflow: workflow,
      members: members,
      allProfiles: AgentProfilesService.instance.notifier.data.profiles,
    );
    final nodes = session.resolutionCase?.nodes ?? const <WorkNode>[];
    final plan = session.plan;
    final ticketKeys = {
      for (final item in plan)
        if (item.text.planTicketKey case final key when key.isNotEmpty) key,
    };
    final links = _linksOf(session);
    final steps = [
      for (final step in timeline.steps)
        if (!step.isFree) step,
    ];

    final drafts = [
      for (final item in plan)
        _taskOf(
          item: item,
          runs: _runsOf(
            item,
            steps: steps,
            nodes: nodes,
            isMultiTicket: ticketKeys.length > 1,
          ),
          nodes: nodes,
          links: links,
          owner: _ownerOf(item, members, memberIds),
        ),
    ];
    final current = plan.current?.id;
    final anyRunning = drafts.any(
      (task) => task.status == PlanTaskStatus.running,
    );
    final tasks = [
      for (final task in drafts)
        if (!anyRunning &&
            session.isRunning &&
            !task.hasStep &&
            task.item.id == current)
          task.copyWith(status: PlanTaskStatus.running)
        else
          task,
    ];

    // El ticket de la sesión ya está en su título: sus tareas van sueltas,
    // un grupo con ese mismo ticket solo duplicaba.
    final ownTicket = session.title.planTicketKey;
    bool grouped(PlanTaskView task) =>
        task.hasTicket && task.ticketKey != ownTicket;
    return SessionPlanView(
      projectId: project.id,
      sessionId: session.id,
      loose: [
        for (final task in tasks)
          if (!grouped(task)) task,
      ],
      groups: [
        for (final key in {
          for (final task in tasks)
            if (grouped(task)) task.ticketKey,
        })
          _groupOf(session.id, key, [
            for (final task in tasks)
              if (task.ticketKey == key) task,
          ], currentItemId: current),
      ],
      done: plan.doneCount,
      running: tasks
          .where((task) => task.status == PlanTaskStatus.running)
          .length,
      total: plan.length - plan.discardedCount,
      discarded: plan.discardedCount,
      chain: [
        for (final node in nodes)
          SessionThreadViewModel.stepTitleOf(workflow, node.id, node),
      ],
      selectedItemId: data.selectedOf(session.id),
      workDir: _workDirOf(session, project.workingDirectory),
    );
  }

  static final _cdPattern = RegExp(r'^\s*cd\s+("([^"]+)"|(\S+))\s*(&&|;|$)');

  /// El worktree de la sesión: los agentes entran con `cd <dir> && …` en
  /// cada comando, así que el último `cd` absoluto es dónde trabaja ahora.
  String _workDirOf(Session session, String projectDir) {
    for (final message in session.messages.reversed) {
      for (final call in message.toolCalls.reversed) {
        final match = _cdPattern.firstMatch(call.target);
        final dir = match?.group(2) ?? match?.group(3) ?? '';
        if (dir.startsWith('/')) return dir;
      }
    }
    return projectDir;
  }

  /// Un clic en el encabezado de un grupo: lo abre o lo pliega y deja
  /// abierta la sesión a la que pertenece.
  void openGroup(String projectId, String sessionId, PlanTicketGroup group) {
    toggleGroup(sessionId, group);
    WorkspaceService.instance.notifier.openSession(projectId, sessionId);
  }

  /// Abre o pliega el grupo de [ticketKey].
  void toggleGroup(String sessionId, PlanTicketGroup group) => transformState(
    (state) =>
        state.withExpanded(sessionId, group.ticketKey, group.isCollapsed),
  );

  /// La tarea queda elegida: resaltada en la lista mientras su detalle está
  /// abierto.
  void select(String sessionId, String itemId) =>
      transformState((state) => state.withSelected(sessionId, itemId));

  /// El detalle se cerró: la tarea deja de estar resaltada.
  void deselect(String sessionId) =>
      transformState((state) => state.withoutSelected(sessionId));

  /// La tarea [itemId] de la sesión, con su plan, para el detalle; null si
  /// la sesión o la tarea ya no existen.
  ({SessionPlanView plan, PlanTaskView task})? detailOf(
    List<Project> projects,
    String projectId,
    String sessionId,
    String itemId,
  ) {
    final project = projects
        .where((candidate) => candidate.id == projectId)
        .firstOrNull;
    final session = project?.sessions
        .where((candidate) => candidate.id == sessionId)
        .firstOrNull;
    if (project == null || session == null) return null;
    final plan = planViewOf(project, session);
    final task = [
      ...plan.loose,
      for (final group in plan.groups) ...group.tasks,
    ].where((candidate) => candidate.item.id == itemId).firstOrNull;
    return task == null ? null : (plan: plan, task: task);
  }

  /// «✓ Marcar como completa»: una acción a propósito, desde el detalle.
  void complete(SessionPlanView plan, PlanTaskView task) {
    if (task.item.done || task.item.discarded) return;
    _projects.togglePlanItem(plan.projectId, plan.sessionId, task.item.id);
  }

  /// «Descartar»: no se hace, y queda dicho en el hilo.
  void discard(SessionPlanView plan, PlanTaskView task) =>
      _projects.discardPlanItem(plan.projectId, plan.sessionId, task.item.id);

  /// El texto entero de la tarea, al portapapeles.
  Future<void> copy(PlanTaskView task) =>
      Clipboard.setData(ClipboardData(text: task.item.text));

  /// Abre el ticket en el navegador.
  Future<void> openTicket(PlanTaskView task) => openExternalUrl(task.ticketUrl);

  /// «Ir al paso en el hilo»: la pestaña «Hilo», desplazada hasta el paso.
  void goToStep(SessionPlanView plan, PlanTaskView task) {
    if (!task.hasStep) return;
    _threads.focusStep(plan.projectId, plan.sessionId, task.stepKey);
  }

  PlanTicketGroup _groupOf(
    String sessionId,
    String ticketKey,
    List<PlanTaskView> tasks, {
    required String? currentItemId,
  }) {
    final isActive = tasks.any(
      (task) =>
          task.status == PlanTaskStatus.running ||
          task.item.id == currentItemId,
    );
    return PlanTicketGroup(
      ticketKey: ticketKey,
      topic: tasks.firstOrNull?.item.text.planTopic ?? '',
      tasks: tasks,
      done: tasks.where((task) => task.item.done).length,
      total: tasks.where((task) => !task.item.discarded).length,
      isCollapsed: !(data.isExpanded(sessionId, ticketKey) ?? isActive),
    );
  }

  PlanTaskView _taskOf({
    required SessionPlanItem item,
    required List<ThreadStep> runs,
    required List<WorkNode> nodes,
    required _TicketLinks links,
    required ThreadAgentBadge? owner,
  }) {
    final latest = runs.lastOrNull;
    final status = switch ((item.discarded, latest?.status, item.done)) {
      (true, _, _) => PlanTaskStatus.discarded,
      (false, ThreadStepStatus.running, _) => PlanTaskStatus.running,
      (false, _, true) => PlanTaskStatus.done,
      (false, ThreadStepStatus.failed, false) => PlanTaskStatus.failed,
      (false, _, false) => PlanTaskStatus.pending,
    };
    final ticketKey = item.text.planTicketKey;
    final said = latest?.items
        .whereType<ThreadStepText>()
        .where((text) => text.role == ChatRole.assistant)
        .lastOrNull;
    return PlanTaskView(
      item: item,
      title: item.text.planShortTitle,
      status: status,
      version: runs.length,
      ticketKey: ticketKey,
      ticketUrl: switch (item.text.planGithubIssueUrl) {
        '' => _urlOf(links, ticketKey),
        final github => github,
      },
      owner: latest?.owner ?? owner,
      durationMs: switch (status) {
        PlanTaskStatus.running => latest?.durationMs ?? 0,
        PlanTaskStatus.done ||
        PlanTaskStatus.pending ||
        PlanTaskStatus.failed ||
        PlanTaskStatus.discarded => runs.fold(
          0,
          (sum, run) => sum + run.durationMs,
        ),
      },
      stepKey: latest?.key ?? '',
      stepNumber: switch (latest) {
        final ThreadStep step =>
          nodes.indexWhere((node) => node.id == step.workNodeId) + 1,
        null => 0,
      },
      startedAt: latest?.startedAt,
      toolTotals: latest?.toolTotals ?? const [],
      lastSaid: _excerptOf(said?.text ?? ''),
      lastSaidAt: said?.at,
    );
  }

  /// Las corridas del paso del flujo que hace [item], de la más vieja a la
  /// más nueva. Se reconoce por el verbo («Planificar» ↔ el paso
  /// «Planificar»); si ningún paso lo comparte, por el puesto del punto. Con
  /// varios tickets en el plan, solo cuentan los pasos que nombran el de
  /// este punto: el «Planificar» de un ticket no es el del otro.
  static List<ThreadStep> _runsOf(
    SessionPlanItem item, {
    required List<ThreadStep> steps,
    required List<WorkNode> nodes,
    required bool isMultiTicket,
  }) {
    final ticketKey = item.text.planTicketKey;
    final scoped = [
      for (final step in steps)
        if (!isMultiTicket || ticketKey.isEmpty || _mentions(step, ticketKey))
          step,
    ];
    final verb = item.text.planShortTitle.planVerb;
    final byVerb = [
      for (final step in scoped)
        if (verb.isNotEmpty && step.title.planVerb == verb) step,
    ];
    final role = item.ownerRole ?? '';
    final roleOfNode = {for (final node in nodes) node.id: node.ownerRole};
    // El puesto es una pista más débil que el verbo: solo vale para lo que
    // todavía falta (es lo que ese puesto está haciendo ahora). Para algo ya
    // hecho le atribuiría el tiempo de otra tarea del mismo puesto.
    final matches = byVerb.isNotEmpty || !item.pending
        ? byVerb
        : [
            for (final step in scoped)
              if (role.isNotEmpty && roleOfNode[step.workNodeId] == role) step,
          ];
    final latest =
        matches
            .where((step) => step.status != ThreadStepStatus.pending)
            .lastOrNull ??
        matches.lastOrNull;
    if (latest == null) return const [];
    return [
      for (final step in matches)
        if (step.workNodeId == latest.workNodeId &&
            (step.status != ThreadStepStatus.pending || step == latest))
          step,
    ];
  }

  static bool _mentions(ThreadStep step, String ticketKey) =>
      step.messages.any((message) => message.text.contains(ticketKey));

  /// El miembro que ocupa el puesto del punto, con su sigla y su color.
  ThreadAgentBadge? _ownerOf(
    SessionPlanItem item,
    List<AgentProfile> members,
    List<String> memberIds,
  ) {
    final member = memberForRole(members, item.ownerRole ?? '');
    return member == null ? null : _activity.badgeOf(member, memberIds);
  }

  /// Lo último que dijo, sin los bloques de código ni el cierre
  /// `keel-outcome`: en el detalle va la idea, no el reporte.
  static String _excerptOf(String text) {
    final prose = text
        .replaceAll(_fence, '')
        .replaceAll(_blankRuns, '\n\n')
        .trim();
    if (prose.length <= _lastSaidChars) return prose;
    return '${prose.substring(0, _lastSaidChars).trimRight()}…';
  }

  /// Dónde se abre [ticketKey]: el enlace que se nombró, o el armado con el
  /// espacio de Linear de la sesión. Vacío si no hay con qué.
  static String _urlOf(_TicketLinks links, String ticketKey) {
    if (ticketKey.isEmpty || ticketKey.contains('#')) return '';
    return links.byKey[ticketKey] ??
        switch (links.linearWorkspace) {
          '' => '',
          final workspace => 'https://linear.app/$workspace/issue/$ticketKey',
        };
  }

  _TicketLinks _linksOf(Session session) {
    final cached = _ticketLinks[session.id];
    if (cached != null && cached.messages == session.messages.length) {
      return cached.links;
    }
    final byKey = <String, String>{};
    var workspace = '';
    for (final text in [
      session.request,
      for (final message in session.messages) message.text,
    ]) {
      for (final match in _linearIssue.allMatches(text)) {
        byKey.putIfAbsent(match.group(2) ?? '', () => match.group(0) ?? '');
      }
      if (workspace.isEmpty) {
        workspace = _linearWorkspace.firstMatch(text)?.group(1) ?? '';
      }
    }
    final _TicketLinks links = (byKey: byKey, linearWorkspace: workspace);
    _ticketLinks[session.id] = (
      messages: session.messages.length,
      links: links,
    );
    return links;
  }
}

mixin SessionPlanService {
  static final ReactiveNotifier<SessionPlanViewModel> instance =
      ReactiveNotifier<SessionPlanViewModel>(SessionPlanViewModel.new);
}
