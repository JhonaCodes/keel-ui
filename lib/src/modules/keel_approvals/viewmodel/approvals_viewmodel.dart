import 'dart:async';
import 'dart:io';

import 'package:keel_core/integrations/gpt_mcp/gpt_mcp.dart';
import 'package:keel_core/modules/agents/model/permission_request.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/gpt_mcp_node/gpt_mcp_node.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_action.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_category.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_detail.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_filter.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_history_entry.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_record.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_route.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approvals_state.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';
import 'package:keel_ui/src/modules/keel_approvals/repository/approvals_repository.dart';
import 'package:keel_ui/src/modules/keel_approvals/service/approval_desktop_notifier.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// Lo que todas las máquinas del dueño esperan que decida, en un solo lugar.
///
/// Las de ESTA máquina salen de su propio estado —las decisiones y permisos
/// que esperan sus sesiones, los pedidos de carpeta de su GPT MCP— y por eso
/// aparecen al instante y sin sesión iniciada; se contestan acá con las
/// mismas llamadas que usa el chat. Las de las OTRAS máquinas salen de
/// keel-api (`GET /approvals?status=pending`, cada 10 s mientras hay sesión)
/// y solo admiten aprobar o denegar (`PUT /approvals/{id}/decision`).
///
/// Una aprobación de keel-api cuyo nodo es esta máquina se omite: lo que
/// esta máquina espera ya está en su propio estado, y si su nodo la espejó,
/// su `SessionApprovals` la cierra como «resuelta en otro lado» al ver la
/// decisión contestada.
///
/// Cuando aparece una nueva, la anuncia: el aviso de abajo a la derecha y,
/// si Keel no está al frente, una notificación de macOS.
class ApprovalsViewModel extends ViewModel<ApprovalsState> {
  ApprovalsViewModel() : super(const ApprovalsState());

  static const Duration pollEvery = Duration(seconds: 10);
  static const Duration toastFor = Duration(seconds: 15);

  /// keel-api toma hasta 200 por pedido.
  static const int _pendingLimit = 200;
  static const int _historyLimit = 60;

  static const _sources = [
    'projects',
    'gptMcpNode',
    'keelAccount',
    'desktopNode',
    'keelNodes',
  ];

  ApprovalsRepository get _repository => const ApprovalsRepository();
  ProjectsViewModel get _projects => ProjectsService.instance.notifier;
  GptMcpNodeViewModel get _gpt => GptMcpNodeService.instance.notifier;
  KeelAccountViewModel get _account => KeelAccountService.instance.notifier;
  DesktopNodeViewModel get _node => DesktopNodeService.instance.notifier;
  KeelNodesViewModel get _nodes => KeelNodesService.instance.notifier;
  ApprovalDesktopNotifier get _desktop =>
      ApprovalDesktopNotifierService.instance.notifier;

  Timer? _poller;
  Timer? _toastTimer;

  /// Lo último que keel-api listó: pendientes y lo reciente para el
  /// historial.
  List<ApprovalRecord> _remote = const [];
  List<ApprovalRecord> _recent = const [];

  /// Las que se están viendo ahora: solo una que no esté acá se anuncia.
  final Set<String> _known = {};

  /// Cuándo apareció cada permiso de un turno, que no trae hora propia.
  final Map<String, DateTime> _firstSeen = {};

  /// La primera lista de keel-api de una sesión no anuncia nada: eso ya
  /// estaba esperando.
  bool _remotePrimed = false;
  bool _reading = false;

  /// Invalida las lecturas previas a un cambio de cuenta o a una decisión
  /// aceptada. Un sondeo atrasado podría volver a ofrecer la misma tarjeta.
  int _generation = 0;

  @override
  void init() {
    final local = _localApprovals();
    _known.addAll(local.map((approval) => approval.id));
    updateSilently(
      data.copyWith(pending: local, isSignedIn: _account.data.isSignedIn),
    );
  }

  @override
  Future<void> setupListeners({
    List<String> currentListeners = const [],
  }) async {
    _projects.addListener(_rebuild);
    _gpt.addListener(_rebuild);
    _node.addListener(_rebuild);
    _nodes.addListener(_rebuild);
    _account.addListener(_syncAccount);
    _syncAccount();
    await super.setupListeners(currentListeners: _sources);
  }

  @override
  Future<void> removeListeners({
    List<String> currentListeners = const [],
  }) async {
    _projects.removeListener(_rebuild);
    _gpt.removeListener(_rebuild);
    _node.removeListener(_rebuild);
    _nodes.removeListener(_rebuild);
    _account.removeListener(_syncAccount);
    _stopPolling();
    _toastTimer?.cancel();
    await super.removeListeners(currentListeners: _sources);
  }

  @override
  void dispose() {
    _stopPolling();
    _toastTimer?.cancel();
    super.dispose();
  }

  void select(ApprovalFilter filter) =>
      transformState((state) => state.copyWith(filter: filter));

  /// Lee otra vez las de las otras máquinas y el historial.
  Future<void> refresh() async {
    if (!_account.data.isSignedIn || _reading) return;
    _reading = true;
    final generation = _generation;
    transformState((state) => state.copyWith(loading: true));
    final pending = await _repository.list(
      status: ApprovalStatus.pending.wire,
      limit: _pendingLimit,
    );
    if (generation != _generation || isDisposed) return;
    final recent = await _repository.list(
      status: ApprovalsRepository.allStatuses,
      limit: _historyLimit,
    );
    if (generation != _generation || isDisposed) return;
    _reading = false;
    pending.when(
      ok: (page) {
        _remote = page.approvals;
        if (!_remotePrimed) {
          _remotePrimed = true;
          _known.addAll(page.approvals.map(_remoteKey));
        }
      },
      err: (failure) =>
          transformState((state) => state.copyWith(failure: failure)),
    );
    recent.when(
      ok: (page) => _recent = page.approvals
          .where((record) => record.status != ApprovalStatus.pending)
          .toList(growable: false),
      err: (failure) =>
          transformState((state) => state.copyWith(failure: failure)),
    );
    if (pending.isOk && recent.isOk) {
      transformState((state) => state.copyWith(clearFailure: true));
    }
    _askForUnknownNodes();
    transformState((state) => state.copyWith(loading: false));
    _rebuild();
  }

  /// Decide [approval] con [action]: por keel-api si es de otra máquina,
  /// con la misma llamada que usa el chat si es de esta.
  Future<void> decide(PendingApproval approval, ApprovalAction action) async {
    if (data.isAnswering(approval.id)) return;
    transformState(
      (state) => state.copyWith(
        answering: [...state.answering, approval.id],
        clearFailure: true,
        clearLocalError: true,
        clearToast: state.toast?.id == approval.id,
      ),
    );
    switch (approval.route) {
      case ApprovalRoute.remote:
        await _decideRemote(approval, action);
      case ApprovalRoute.sessionDecision:
        await _answerDecision(approval, action);
      case ApprovalRoute.turnPermission:
        await _projects.respondToSessionPermission(
          approval.projectId,
          approval.sessionId,
          grant: action.approves,
        );
      case ApprovalRoute.gptAccess:
        await _answerGpt(approval, action);
    }
    if (isDisposed) return;
    transformState(
      (state) => state.copyWith(
        answering: state.answering.where((id) => id != approval.id).toList(),
      ),
    );
    _rebuild();
  }

  /// «Abrir la sesión»: la sesión de esta máquina que pide [approval].
  void openSession(PendingApproval approval) {
    if (!approval.opensSession) return;
    WorkspaceService.instance.notifier.openSession(
      approval.projectId,
      approval.sessionId,
    );
  }

  void dismissToast() {
    _toastTimer?.cancel();
    transformState((state) => state.copyWith(clearToast: true));
  }

  Future<void> _decideRemote(
    PendingApproval approval,
    ApprovalAction action,
  ) async {
    final decided = await _repository.decide(
      approval.remoteId,
      approve: action.approves,
    );
    if (isDisposed) return;
    decided.when(
      ok: (record) {
        if (_reading) {
          _generation++;
          _reading = false;
          transformState((state) => state.copyWith(loading: false));
        }
        _remote = _remote
            .where((pending) => pending.id != record.id)
            .toList(growable: false);
        _recent = [record, ..._recent];
      },
      err: (failure) =>
          transformState((state) => state.copyWith(failure: failure)),
    );
  }

  /// Contesta la decisión como la contesta su tarjeta del chat: un permiso
  /// que suspendió un turno con su alcance; un paso con aprobar o rechazar;
  /// un permiso sin turno vivo con «approve» / «deny», como lo contesta
  /// keel-core cuando llega desde la app.
  Future<void> _answerDecision(
    PendingApproval approval,
    ApprovalAction action,
  ) async {
    final decision = _liveDecision(approval);
    final answer = switch (decision) {
      SessionDecision(kind: SessionDecisionKind.permission, blocking: false) =>
        action.approves ? 'approve' : 'deny',
      _ => '',
    };
    final refusal = await _projects.answerSessionDecision(
      approval.projectId,
      approval.sessionId,
      approval.decisionId,
      answer: answer,
      approve: action.approves,
      scope: action.permissionScope,
    );
    if (refusal case final refusal?) {
      transformState((state) => state.copyWith(localError: refusal));
    }
  }

  /// Un pedido de carpeta de GPT, como lo contesta la sección GPT MCP. Dar
  /// solo lectura a un pedido de escritura concede la carpeta en lectura y
  /// descarta el pedido.
  Future<void> _answerGpt(
    PendingApproval approval,
    ApprovalAction action,
  ) async {
    final request = _gpt.data.requests
        .where((request) => request.id == approval.gptRequestId)
        .firstOrNull;
    if (request == null) return;
    switch ((action, request.mode)) {
      case (ApprovalAction.grantRead, GptAccessMode.write):
        await _gpt.setGrant(request.path, GptAccessMode.read);
        await _gpt.decide(request.id, GptAccessDecision.deny);
      case (ApprovalAction.deny, _):
        await _gpt.decide(request.id, GptAccessDecision.deny);
      case _:
        await _gpt.decide(request.id, GptAccessDecision.approve);
    }
    if (_gpt.data.error case final error?) {
      transformState((state) => state.copyWith(localError: error));
    }
  }

  SessionDecision? _liveDecision(PendingApproval approval) => _projects
      .data
      .projects
      .where((project) => project.id == approval.projectId)
      .expand((project) => project.sessions)
      .where((session) => session.id == approval.sessionId)
      .expand((session) => session.pendingDecisions)
      .where((decision) => decision.id == approval.decisionId)
      .firstOrNull;

  void _syncAccount() {
    final signedIn = _account.data.isSignedIn;
    if (signedIn == data.isSignedIn && (_poller != null) == signedIn) return;
    _generation++;
    if (signedIn) {
      transformState((state) => state.copyWith(isSignedIn: true));
      _poller?.cancel();
      _poller = Timer.periodic(pollEvery, (_) => unawaited(refresh()));
      unawaited(refresh());
      return;
    }
    _stopPolling();
    _remote = const [];
    _recent = const [];
    _remotePrimed = false;
    transformState(
      (state) => state.copyWith(
        isSignedIn: false,
        loading: false,
        history: const [],
        clearFailure: true,
      ),
    );
    _rebuild();
  }

  void _stopPolling() {
    _poller?.cancel();
    _poller = null;
    _reading = false;
  }

  /// Rearma la lista con lo último de esta máquina y de keel-api, y anuncia
  /// la más nueva de las que aparecieron.
  void _rebuild() {
    if (isDisposed) return;
    final pending = [..._localApprovals(), ..._remoteApprovals()];
    final appeared = pending.where((approval) => !_known.contains(approval.id));
    final newest = appeared.fold<PendingApproval?>(
      null,
      (latest, approval) =>
          latest == null || approval.createdAt.isAfter(latest.createdAt)
          ? approval
          : latest,
    );
    final current = pending.map((approval) => approval.id).toSet();
    _known
      ..clear()
      ..addAll(current);
    _firstSeen.removeWhere((id, _) => !current.contains(id));
    final toastGone =
        data.toast != null &&
        !pending.any((approval) => approval.id == data.toast?.id);
    final next = data.copyWith(
      pending: pending,
      history: _recent.map(_historyEntry).toList(growable: false),
      toast: newest,
      clearToast: newest == null && toastGone,
    );
    if (next != data) updateState(next);
    if (newest != null) _announce(newest);
  }

  void _announce(PendingApproval approval) {
    _toastTimer?.cancel();
    _toastTimer = Timer(toastFor, dismissToast);
    unawaited(_desktop.announce(approval));
  }

  /// Si keel-api nombra un nodo que la lista de máquinas no tiene, la lee
  /// de nuevo para poner su nombre.
  void _askForUnknownNodes() {
    final nodes = _nodes.data;
    final unknown = [
      ..._remote,
      ..._recent,
    ].any((record) => nodes.byId(record.nodeId) == null);
    if (unknown && !nodes.loading) unawaited(_nodes.refresh());
  }

  String get _localMachine => Platform.localHostname;

  String _machineOf(String nodeId) =>
      _nodes.data.byId(nodeId)?.displayName ?? nodeId;

  static String _remoteKey(ApprovalRecord record) => 'remote:${record.id}';

  List<PendingApproval> _localApprovals() {
    final machine = _localMachine;
    final local = <PendingApproval>[
      for (final project in _projects.data.projects)
        for (final session in project.sessions) ...[
          if (session.pendingPermission case final permission?)
            _turnPermission(project, session, permission, machine),
          for (final decision in session.pendingDecisions)
            if (decision.kind != SessionDecisionKind.question)
              _sessionDecision(project, session, decision, machine),
        ],
      for (final request in _gpt.data.requests) _gptAccess(request, machine),
    ];
    return local..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<PendingApproval> _remoteApprovals() {
    final localNode = _node.data.nodeId;
    return _remote
        .where((record) => localNode.isEmpty || record.nodeId != localNode)
        .map(_remoteApproval)
        .toList(growable: false);
  }

  PendingApproval _turnPermission(
    Project project,
    Session session,
    PermissionRequest permission,
    String machine,
  ) {
    final id =
        'turn:${session.id}:${Object.hash(permission.toolName, permission.message)}';
    return PendingApproval(
      id: id,
      route: ApprovalRoute.turnPermission,
      category: ApprovalCategory.permission,
      title: permission.toolName,
      text: permission.message,
      machine: machine,
      isLocal: true,
      createdAt: _firstSeen.putIfAbsent(id, DateTime.now),
      actions: const [ApprovalAction.deny, ApprovalAction.approve],
      project: project.name,
      sessionTitle: session.title,
      agent: _agentName(project, session, permission.requestedBy ?? ''),
      projectId: project.id,
      sessionId: session.id,
    );
  }

  PendingApproval _sessionDecision(
    Project project,
    Session session,
    SessionDecision decision,
    String machine,
  ) {
    final isPermission = decision.kind == SessionDecisionKind.permission;
    return PendingApproval(
      id: 'decision:${session.id}:${decision.id}',
      route: ApprovalRoute.sessionDecision,
      category: isPermission
          ? ApprovalCategory.permission
          : ApprovalCategory.step,
      title: decision.title,
      text: decision.detail,
      isVerbatim: isPermission,
      machine: machine,
      isLocal: true,
      createdAt: decision.createdAt,
      actions: switch ((isPermission, decision.blocking)) {
        (true, true) => const [
          ApprovalAction.deny,
          ApprovalAction.approveOnce,
          ApprovalAction.approveSession,
          ApprovalAction.approveAgent,
          ApprovalAction.approveAlways,
        ],
        _ => const [ApprovalAction.deny, ApprovalAction.approve],
      },
      project: project.name,
      sessionTitle: session.title,
      agent: _agentName(project, session, decision.profileId),
      projectId: project.id,
      sessionId: session.id,
      decisionId: decision.id,
    );
  }

  PendingApproval _gptAccess(GptAccessRequest request, String machine) =>
      PendingApproval(
        id: 'gpt:${request.id}',
        route: ApprovalRoute.gptAccess,
        category: ApprovalCategory.gpt,
        title: request.path,
        text: request.reason,
        machine: machine,
        isLocal: true,
        createdAt: request.requestedAt,
        actions: switch (request.mode) {
          GptAccessMode.write => const [
            ApprovalAction.deny,
            ApprovalAction.grantRead,
            ApprovalAction.grantReadWrite,
          ],
          GptAccessMode.read => const [
            ApprovalAction.deny,
            ApprovalAction.grantRead,
          ],
        },
        gptRequestId: request.id,
        gptPath: request.path,
      );

  PendingApproval _remoteApproval(ApprovalRecord record) => PendingApproval(
    id: _remoteKey(record),
    route: ApprovalRoute.remote,
    category: record.category,
    title: record.title,
    text: switch (record.detail) {
      ApprovalDetail(:final question) when question.isNotEmpty => question,
      ApprovalDetail(:final reason) => reason,
    },
    isVerbatim: record.category == ApprovalCategory.permission,
    machine: _machineOf(record.nodeId),
    createdAt: record.createdAt,
    actions: const [ApprovalAction.deny, ApprovalAction.approve],
    project: record.detail.project,
    sessionTitle: record.detail.sessionTitle,
    agent: record.detail.agent,
    remoteId: record.id,
  );

  ApprovalHistoryEntry _historyEntry(ApprovalRecord record) =>
      ApprovalHistoryEntry(
        id: record.id,
        category: record.category,
        title: record.title,
        machine: _machineOf(record.nodeId),
        status: record.status,
        createdAt: record.createdAt,
        decidedBy: record.decidedBy ?? '',
        endedAt: record.decidedAt ?? record.resolvedAt,
        message: record.message ?? '',
      );

  String _agentName(Project project, Session session, String profileId) =>
      _projects
          .membersOf(project, session: session)
          .where((member) => member.id == profileId)
          .firstOrNull
          ?.name ??
      '';
}

mixin ApprovalsService {
  static final ReactiveNotifier<ApprovalsViewModel> instance =
      ReactiveNotifier<ApprovalsViewModel>(ApprovalsViewModel.new);
}
