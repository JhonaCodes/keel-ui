import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/modules/projects/model/review/pr_review_comment.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_notice.dart';

/// Keel watching the pull request a session opened, for review comments the
/// session has not been told about yet.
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
    this.isClosed = false,
    this.notice,
  });

  final String sessionId;
  final String projectId;
  final String pullRequestUrl;
  final int pullRequestNumber;
  final DateTime since;
  final Set<String> seenIds;

  /// The pull request was merged or closed: nothing more to watch.
  final bool isClosed;
  final PrReviewNotice? notice;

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

  factory PrReviewWatch.fromJson(Map<String, dynamic> json) => PrReviewWatch(
    sessionId: json['id'] as String,
    projectId: json['projectId'] as String,
    pullRequestUrl: json['pullRequestUrl'] as String,
    pullRequestNumber: json['pullRequestNumber'] as int,
    since: DateTime.parse(json['since'] as String),
    seenIds: {...(json['seenIds'] as List).cast<String>()},
    isClosed: json['isClosed'] as bool,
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
    'isClosed': isClosed,
    'notice': notice?.toJson(),
  };

  PrReviewWatch copyWith({
    String? sessionId,
    String? projectId,
    String? pullRequestUrl,
    int? pullRequestNumber,
    DateTime? since,
    Set<String>? seenIds,
    bool? isClosed,
    PrReviewNotice? notice,
    bool clearNotice = false,
  }) => PrReviewWatch(
    sessionId: sessionId ?? this.sessionId,
    projectId: projectId ?? this.projectId,
    pullRequestUrl: pullRequestUrl ?? this.pullRequestUrl,
    pullRequestNumber: pullRequestNumber ?? this.pullRequestNumber,
    since: since ?? this.since,
    seenIds: seenIds ?? this.seenIds,
    isClosed: isClosed ?? this.isClosed,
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
          isClosed == other.isClosed &&
          notice == other.notice;

  @override
  int get hashCode => Object.hash(
    sessionId,
    projectId,
    pullRequestUrl,
    pullRequestNumber,
    since,
    Object.hashAllUnordered(seenIds),
    isClosed,
    notice,
  );
}
