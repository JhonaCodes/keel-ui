import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/integrations/git_worktree/git_worktree.dart';

import 'package:keel_ui/src/modules/projects/model/review/pr_review_comment.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';
import 'package:keel_ui/src/modules/projects/model/review/pull_request_state.dart';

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

  test('merged and its cleanup survive a restart; a watch saved before '
      'merged existed loads closed, never merged', () {
    final merged = PrReviewWatch(
      sessionId: 's1',
      projectId: 'p1',
      pullRequestUrl: 'https://github.com/o/r/pull/7',
      pullRequestNumber: 7,
      since: since,
      state: PullRequestState.merged,
      cleanup: const [
        MergedCleanupStep(
          kind: MergedCleanupStepKind.removeWorktree,
          result: WorktreeStepResult.skipped,
          reason: MergedCleanupReason.uncommittedChanges,
          detail: '/work/r-feat',
        ),
      ],
    );

    final reloaded = PrReviewWatch.fromJson(merged.toJson());
    expect(reloaded, merged);
    expect(reloaded.isMerged && reloaded.isClosed, isTrue);

    final legacy = merged.toJson()
      ..remove('state')
      ..remove('cleanup')
      ..['isClosed'] = true;
    expect(PrReviewWatch.fromJson(legacy).state, PullRequestState.closed);
    legacy['isClosed'] = false;
    expect(PrReviewWatch.fromJson(legacy).state, PullRequestState.open);
  });
}
