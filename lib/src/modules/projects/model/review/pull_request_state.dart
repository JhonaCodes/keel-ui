/// Where a session's pull request stands on GitHub.
///
/// [closed] is closed without merging. [merged] is what turns the session's
/// closing card violet and triggers the worktree cleanup.
enum PullRequestState {
  open,
  merged,
  closed;

  bool get isOpen => this == open;

  /// From `gh pr view --json state,mergedAt`: `MERGED` (or a `mergedAt`),
  /// `OPEN`, and anything else is closed.
  static PullRequestState fromGh(String state, {String? mergedAt}) =>
      switch ((state, mergedAt)) {
        ('MERGED', _) => merged,
        (_, final String at) when at.isNotEmpty => merged,
        ('OPEN', _) => open,
        _ => closed,
      };
}
