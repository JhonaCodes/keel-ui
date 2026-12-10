/// Where deciding an approval goes.
enum ApprovalRoute {
  /// Another machine's: `PUT /approvals/{id}/decision` on keel-api.
  remote,

  /// A decision a session on this machine is waiting on (a tool permission
  /// or a step), answered as its chat answers it.
  sessionDecision,

  /// The permission a running turn on this machine is suspended on.
  turnPermission,

  /// A folder GPT asked for on this machine.
  gptAccess,
}
