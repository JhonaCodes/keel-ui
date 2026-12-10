import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';

/// Each session's pull request watch, one record per session: the comment
/// ids already sent survive a restart, so nothing is sent twice.
class PrReviewWatchRepository {
  static const _prefix = 'pr_review_watch_';

  Future<List<PrReviewWatch>> load() async {
    final records = await LocalDatabase.getAllWithPrefix(_prefix);
    return records.map(PrReviewWatch.fromJson).toList();
  }

  Future<void> save(PrReviewWatch watch) =>
      LocalDatabase.put('$_prefix${watch.sessionId}', watch.toJson());
}
