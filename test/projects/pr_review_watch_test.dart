import 'package:flutter_test/flutter_test.dart';

import 'package:keel_ui/src/modules/projects/model/review/pr_review_comment.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';

void main() {
  final since = DateTime.utc(2026, 12, 10, 12);

  PrReviewComment comment(String id, String author, DateTime at) =>
      PrReviewComment(
        id: id,
        author: author,
        url: 'https://github.com/o/r/pull/7#$id',
        excerpt: 'finding',
        createdAt: at,
      );

  test('only comments not seen, not own and newer than the watch are new; '
      'once marked seen they are never new again', () {
    final watch = PrReviewWatch(
      sessionId: 's1',
      projectId: 'p1',
      pullRequestUrl: 'https://github.com/o/r/pull/7',
      pullRequestNumber: 7,
      since: since,
      seenIds: {'line:1'},
    );
    final later = since.add(const Duration(minutes: 5));
    final found = [
      comment('line:1', 'coderabbitai[bot]', later),
      comment('line:2', 'coderabbitai[bot]', later),
      comment('review:3', 'ana', later),
      comment('issue:4', 'Jhonacode', later),
      comment('line:5', 'ana', since.subtract(const Duration(days: 1))),
    ];

    final unseen = watch.unseenOf(found, ownLogin: 'jhonacode');

    expect(unseen.map((c) => c.id), ['line:2', 'review:3']);
    expect(
      watch
          .withSeen(unseen.map((c) => c.id))
          .unseenOf(found, ownLogin: 'jhonacode'),
      isEmpty,
    );
  });
}
