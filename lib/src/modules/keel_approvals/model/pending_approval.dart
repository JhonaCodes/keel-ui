import 'package:keel_ui/src/modules/keel_approvals/model/approval_action.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_category.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_route.dart';

/// One approval waiting for the owner, as a card shows it: what it asks,
/// on which machine, the buttons it offers and where deciding it goes.
///
/// Built by `ApprovalsViewModel` from this machine's own state (its
/// sessions, its GPT MCP) or from keel-api (every other machine). Transient
/// state of the screen: it is never kept or sent, so it carries no
/// `toJson` / `fromJson`.
class PendingApproval {
  const PendingApproval({
    required this.id,
    required this.route,
    required this.category,
    required this.title,
    required this.machine,
    required this.createdAt,
    required this.actions,
    this.isLocal = false,
    this.text = '',
    this.isVerbatim = false,
    this.project = '',
    this.sessionTitle = '',
    this.agent = '',
    this.remoteId = '',
    this.projectId = '',
    this.sessionId = '',
    this.decisionId = '',
    this.gptRequestId = '',
    this.gptPath = '',
  });

  /// Unique among every pending approval, local or remote.
  final String id;
  final ApprovalRoute route;
  final ApprovalCategory category;
  final String title;

  /// The machine's name, as the list groups it.
  final String machine;
  final DateTime createdAt;

  /// The buttons, in the order they show: deny first, the widest yes last.
  final List<ApprovalAction> actions;

  /// Asked on this machine: answered here, with its full options.
  final bool isLocal;

  /// The request whole; the card bounds it and «Ver completo» opens it.
  final String text;

  /// [text] is literal — a command, a path — and not markdown.
  final bool isVerbatim;
  final String project;
  final String sessionTitle;
  final String agent;

  /// The approval's id on keel-api, for [ApprovalRoute.remote].
  final String remoteId;

  /// This machine's project and session, for a session's decision or turn.
  final String projectId;
  final String sessionId;
  final String decisionId;

  /// The GPT MCP request on this machine, and the folder it asks for.
  final String gptRequestId;
  final String gptPath;

  /// «Abrir la sesión» applies: it is a session on this machine.
  bool get opensSession =>
      isLocal && projectId.isNotEmpty && sessionId.isNotEmpty;

  /// The yes the bottom-right notice offers: exactly what was asked, and no
  /// further — a tool permission for this call only, a GPT folder with the
  /// mode it asked for.
  ApprovalAction get quickApproval => switch (route) {
    ApprovalRoute.gptAccess => actions.last,
    ApprovalRoute.remote ||
    ApprovalRoute.sessionDecision ||
    ApprovalRoute.turnPermission => actions.firstWhere(
      (action) => action.approves,
      orElse: () => ApprovalAction.approve,
    ),
  };

  PendingApproval copyWith({
    String? id,
    ApprovalRoute? route,
    ApprovalCategory? category,
    String? title,
    String? machine,
    DateTime? createdAt,
    List<ApprovalAction>? actions,
    bool? isLocal,
    String? text,
    bool? isVerbatim,
    String? project,
    String? sessionTitle,
    String? agent,
    String? remoteId,
    String? projectId,
    String? sessionId,
    String? decisionId,
    String? gptRequestId,
    String? gptPath,
  }) => PendingApproval(
    id: id ?? this.id,
    route: route ?? this.route,
    category: category ?? this.category,
    title: title ?? this.title,
    machine: machine ?? this.machine,
    createdAt: createdAt ?? this.createdAt,
    actions: actions ?? this.actions,
    isLocal: isLocal ?? this.isLocal,
    text: text ?? this.text,
    isVerbatim: isVerbatim ?? this.isVerbatim,
    project: project ?? this.project,
    sessionTitle: sessionTitle ?? this.sessionTitle,
    agent: agent ?? this.agent,
    remoteId: remoteId ?? this.remoteId,
    projectId: projectId ?? this.projectId,
    sessionId: sessionId ?? this.sessionId,
    decisionId: decisionId ?? this.decisionId,
    gptRequestId: gptRequestId ?? this.gptRequestId,
    gptPath: gptPath ?? this.gptPath,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PendingApproval &&
          id == other.id &&
          route == other.route &&
          category == other.category &&
          title == other.title &&
          machine == other.machine &&
          createdAt == other.createdAt &&
          actions.length == other.actions.length &&
          actions.indexed.every(
            (entry) => entry.$2 == other.actions[entry.$1],
          ) &&
          isLocal == other.isLocal &&
          text == other.text &&
          isVerbatim == other.isVerbatim &&
          project == other.project &&
          sessionTitle == other.sessionTitle &&
          agent == other.agent &&
          remoteId == other.remoteId &&
          projectId == other.projectId &&
          sessionId == other.sessionId &&
          decisionId == other.decisionId &&
          gptRequestId == other.gptRequestId &&
          gptPath == other.gptPath;

  @override
  int get hashCode => Object.hashAll([
    id,
    route,
    category,
    title,
    machine,
    createdAt,
    Object.hashAll(actions),
    isLocal,
    text,
    isVerbatim,
    project,
    sessionTitle,
    agent,
    remoteId,
    projectId,
    sessionId,
    decisionId,
    gptRequestId,
    gptPath,
  ]);
}
