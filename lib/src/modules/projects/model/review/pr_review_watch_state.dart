import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/modules/projects/model/review/pr_review_notice.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';

/// Every session's pull request watch, by session id.
class PrReviewWatchState {
  const PrReviewWatchState({this.watches = const {}});

  final Map<String, PrReviewWatch> watches;

  /// The notice the thread of [sessionId] shows, if Keel sent it comments.
  PrReviewNotice? noticeOf(String sessionId) => watches[sessionId]?.notice;

  PrReviewWatchState withWatch(PrReviewWatch watch) =>
      copyWith(watches: {...watches, watch.sessionId: watch});

  PrReviewWatchState copyWith({Map<String, PrReviewWatch>? watches}) =>
      PrReviewWatchState(watches: watches ?? this.watches);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrReviewWatchState &&
          CollectionEquality.map(watches, other.watches);

  @override
  int get hashCode => Object.hashAllUnordered(watches.values);
}
