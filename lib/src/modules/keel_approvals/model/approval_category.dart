/// What kind of thing an approval asks for: the filters of the list and the
/// icon of each card.
enum ApprovalCategory {
  /// A tool a session needs permission to run.
  permission,

  /// A step of a session's flow that needs approval before it runs.
  step,

  /// Something the ChatGPT connector asks for: a folder, a catalog change.
  gpt,

  /// Anything else a node files.
  other;

  /// The `source` of the GPT MCP approvals in keel-api.
  static const gptSource = 'gpt-mcp';

  /// The `kind` of a session's tool permission.
  static const sessionPermissionKind = 'session.permission';

  /// The `kind` of a session's step approval.
  static const sessionApprovalKind = 'session.approval';

  /// The category of an approval keel-api lists with [source] and [kind].
  static ApprovalCategory of({required String source, required String kind}) =>
      switch ((source, kind)) {
        (gptSource, _) => ApprovalCategory.gpt,
        (_, sessionPermissionKind) => ApprovalCategory.permission,
        (_, sessionApprovalKind) => ApprovalCategory.step,
        _ => ApprovalCategory.other,
      };
}
