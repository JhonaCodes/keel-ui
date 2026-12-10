/// One button of an approval card: what deciding with it means.
///
/// An approval from another machine only offers [deny] and [approve] —
/// keel-api takes nothing else. One from this machine offers what its own
/// chat offers: the reach of a tool permission, or the folder mode GPT gets.
enum ApprovalAction {
  deny,
  approve,

  /// A tool permission granted for this call only.
  approveOnce,

  /// … for the rest of this session.
  approveSession,

  /// … for this agent in this project.
  approveAgent,

  /// … always, on this machine.
  approveAlways,

  /// A GPT folder request granted read-only.
  grantRead,

  /// A GPT folder request granted read and write.
  grantReadWrite;

  /// Whether deciding with it says yes.
  bool get approves => this != ApprovalAction.deny;

  /// The reach of a tool permission granted with it, as keel-core names it
  /// (`once | session | profile | app`).
  String get permissionScope => switch (this) {
    ApprovalAction.approveSession => 'session',
    ApprovalAction.approveAgent => 'profile',
    ApprovalAction.approveAlways => 'app',
    ApprovalAction.deny ||
    ApprovalAction.approve ||
    ApprovalAction.approveOnce ||
    ApprovalAction.grantRead ||
    ApprovalAction.grantReadWrite => 'once',
  };
}
