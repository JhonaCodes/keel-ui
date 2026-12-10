import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_check.dart';

/// Where a pull request stands.
enum PullRequestPhase {
  draft,
  open,
  merged,
  closed;

  static PullRequestPhase of(String state, {required bool isDraft}) =>
      switch (state) {
        'MERGED' => merged,
        'CLOSED' => closed,
        _ when isDraft => draft,
        _ => open,
      };
}

/// What the reviewers decided, as `gh pr view --json reviewDecision` says.
enum PullRequestReview {
  none,
  approved,
  changesRequested,
  reviewRequired;

  static PullRequestReview of(String decision) => switch (decision) {
    'APPROVED' => approved,
    'CHANGES_REQUESTED' => changesRequested,
    'REVIEW_REQUIRED' => reviewRequired,
    _ => none,
  };
}

/// A pull request as `gh` answered it at [checkedAt]: its phase, the review
/// decision, whether it conflicts with its base, and every check.
class PullRequestLive {
  const PullRequestLive({
    required this.phase,
    required this.review,
    required this.hasConflicts,
    required this.checks,
    required this.checkedAt,
  });

  final PullRequestPhase phase;
  final PullRequestReview review;
  final bool hasConflicts;
  final List<PullRequestCheck> checks;
  final DateTime checkedAt;

  static const _conflicting = 'CONFLICTING';

  factory PullRequestLive.fromGh(
    Map<String, dynamic> json, {
    required DateTime checkedAt,
  }) => PullRequestLive(
    phase: PullRequestPhase.of(
      json['state'] as String,
      isDraft: json['isDraft'] as bool,
    ),
    review: PullRequestReview.of(json['reviewDecision'] as String? ?? ''),
    hasConflicts: json['mergeable'] == _conflicting,
    checks: [
      ...(json['statusCheckRollup'] as List? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(PullRequestCheck.fromRollup),
    ],
    checkedAt: checkedAt,
  );

  /// Worth asking again: an open pull request with checks still running.
  bool get hasPendingChecks =>
      (phase == PullRequestPhase.open || phase == PullRequestPhase.draft) &&
      checks.any((check) => check.status.isPending);

  int countOf(bool Function(PullRequestCheckStatus status) test) =>
      checks.where((check) => test(check.status)).length;

  int get passedCount =>
      countOf((status) => status == PullRequestCheckStatus.passed);
  int get pendingCount => countOf((status) => status.isPending);
  int get failedCount =>
      countOf((status) => status == PullRequestCheckStatus.failed);
  int get skippedCount =>
      countOf((status) => status == PullRequestCheckStatus.skipped);

  PullRequestLive copyWith({
    PullRequestPhase? phase,
    PullRequestReview? review,
    bool? hasConflicts,
    List<PullRequestCheck>? checks,
    DateTime? checkedAt,
  }) => PullRequestLive(
    phase: phase ?? this.phase,
    review: review ?? this.review,
    hasConflicts: hasConflicts ?? this.hasConflicts,
    checks: checks ?? this.checks,
    checkedAt: checkedAt ?? this.checkedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PullRequestLive &&
          phase == other.phase &&
          review == other.review &&
          hasConflicts == other.hasConflicts &&
          CollectionEquality.list(checks, other.checks) &&
          checkedAt == other.checkedAt;

  @override
  int get hashCode => Object.hash(
    phase,
    review,
    hasConflicts,
    Object.hashAll(checks),
    checkedAt,
  );
}
