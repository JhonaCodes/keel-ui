import 'package:keel_core/integrations/git_worktree/git_worktree.dart';
import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/modules/projects/model/review/pr_review_comment.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_notice.dart';
import 'package:keel_ui/src/modules/projects/model/review/pull_request_state.dart';

/// Keel watching the pull request a session opened, for review comments the
/// session has not been told about yet, and for its merge.
///
/// [seenIds] is what makes it idempotent: a comment id that was already sent
/// (or already there when the watch started) is never sent again. [since]
/// is when the session named its pull request, so comments older than the
/// watch itself are not news.
class PrReviewWatch {
  const PrReviewWatch({
    required this.sessionId,
    required this.projectId,
    required this.pullRequestUrl,
    required this.pullRequestNumber,
    required this.since,
    this.seenIds = const {},
    this.state = PullRequestState.open,
    this.cleanup = const [],
    this.notice,
  });

  final String sessionId;
  final String projectId;
  final String pullRequestUrl;
  final int pullRequestNumber;
  final DateTime since;
  final Set<String> seenIds;

  /// Where the pull request stands. Anything but open ends the watch. A pull
  /// request opened by another account is kept as [PullRequestState.closed]
  /// too: it is not this session's to watch.
  final PullRequestState state;

  /// What the worktree cleanup did when the pull request was merged, step by
  /// step. Empty until then.
  final List<MergedCleanupStep> cleanup;
  final PrReviewNotice? notice;

  /// Nothing more to watch.
  bool get isClosed => !state.isOpen;

  bool get isMerged => state == PullRequestState.merged;

  /// The comments in [found] the session has not been sent: not seen
  /// before, not written by [ownLogin] (the session's own replies go out
  /// with the same `gh` account) and not older than [since].
  List<PrReviewComment> unseenOf(
    List<PrReviewComment> found, {
    required String ownLogin,
  }) => [
    ...found.where(
      (comment) =>
          !seenIds.contains(comment.id) &&
          comment.author.toLowerCase() != ownLogin.toLowerCase() &&
          comment.createdAt.isAfter(since),
    ),
  ];

  PrReviewWatch withSeen(Iterable<String> ids) =>
      copyWith(seenIds: {...seenIds, ...ids});

  /// Watches saved before the merge was told apart only carry `isClosed`:
  /// they load as closed (or open), never as merged.
  factory PrReviewWatch.fromJson(Map<String, dynamic> json) => PrReviewWatch(
    sessionId: json['id'] as String,
    projectId: json['projectId'] as String,
    pullRequestUrl: json['pullRequestUrl'] as String,
    pullRequestNumber: json['pullRequestNumber'] as int,
    since: DateTime.parse(json['since'] as String),
    seenIds: {...(json['seenIds'] as List).cast<String>()},
    state: switch ((json['state'], json['isClosed'])) {
      (final String name, _) => PullRequestState.values.byName(name),
      (_, true) => PullRequestState.closed,
      _ => PullRequestState.open,
    },
    cleanup: [
      ...(json['cleanup'] as List? ?? const []).map(
        (step) => MergedCleanupStep.fromJson(step as Map<String, dynamic>),
      ),
    ],
    notice: switch (json['notice']) {
      final Map<String, dynamic> notice => PrReviewNotice.fromJson(notice),
      _ => null,
    },
  );

  Map<String, dynamic> toJson() => {
    'id': sessionId,
    'projectId': projectId,
    'pullRequestUrl': pullRequestUrl,
    'pullRequestNumber': pullRequestNumber,
    'since': since.toIso8601String(),
    'seenIds': seenIds.toList(),
    'state': state.name,
    'cleanup': [...cleanup.map((step) => step.toJson())],
    'notice': notice?.toJson(),
  };

  PrReviewWatch copyWith({
    String? sessionId,
    String? projectId,
    String? pullRequestUrl,
    int? pullRequestNumber,
    DateTime? since,
    Set<String>? seenIds,
    PullRequestState? state,
    List<MergedCleanupStep>? cleanup,
    PrReviewNotice? notice,
    bool clearNotice = false,
  }) => PrReviewWatch(
    sessionId: sessionId ?? this.sessionId,
    projectId: projectId ?? this.projectId,
    pullRequestUrl: pullRequestUrl ?? this.pullRequestUrl,
    pullRequestNumber: pullRequestNumber ?? this.pullRequestNumber,
    since: since ?? this.since,
    seenIds: seenIds ?? this.seenIds,
    state: state ?? this.state,
    cleanup: cleanup ?? this.cleanup,
    notice: clearNotice ? null : notice ?? this.notice,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrReviewWatch &&
          sessionId == other.sessionId &&
          projectId == other.projectId &&
          pullRequestUrl == other.pullRequestUrl &&
          pullRequestNumber == other.pullRequestNumber &&
          since == other.since &&
          CollectionEquality.set(seenIds, other.seenIds) &&
          state == other.state &&
          CollectionEquality.list(cleanup, other.cleanup) &&
          notice == other.notice;

  @override
  int get hashCode => Object.hash(
    sessionId,
    projectId,
    pullRequestUrl,
    pullRequestNumber,
    since,
    Object.hashAllUnordered(seenIds),
    state,
    Object.hashAll(cleanup),
    notice,
  );
}
