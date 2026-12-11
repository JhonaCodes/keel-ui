import 'package:flutter_test/flutter_test.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/modules/agents/model/github_ref.dart';
import 'package:keel_ui/src/modules/projects/model/review/pull_request_state.dart';
import 'package:keel_ui/src/modules/projects/repository/pr_review_github_repository.dart';

/// What `gh pr view 812 --json state,mergedAt,author,headRefName,comments`
/// answers for each state, and the two `gh api` reads of an open one.
String _view({required String state, String? mergedAt}) =>
    '{"state":"$state","mergedAt":${mergedAt == null ? 'null' : '"$mergedAt"'},'
    '"author":{"login":"jhonacode"},"headRefName":"feat/pr-merged-state",'
    '"comments":[]}';

const _lineComment =
    '{"id":"11","author":"coderabbitai[bot]",'
    '"url":"https://github.com/o/r/pull/812#discussion_r11",'
    '"body":"Nit: rename","createdAt":"2026-12-11T10:00:00Z"}';

void main() {
  final ref = GithubRef.tryParse('https://github.com/o/r/pull/812')!;

  Future<({Result<PrReviewSnapshot, String> result, List<List<String>> calls})>
  fetch(String view) async {
    final calls = <List<String>>[];
    final repository = PrReviewGithubRepository(
      command: (executable, arguments, {workingDirectory}) async {
        calls.add(arguments);
        return switch (arguments) {
          ['pr', 'view', ...] => (exitCode: 0, output: view),
          ['api', '--paginate', final String path, ...]
              when path.endsWith('/comments') =>
            (exitCode: 0, output: _lineComment),
          _ => (exitCode: 0, output: ''),
        };
      },
    );
    return (result: await repository.fetch(ref), calls: calls);
  }

  test(
    'MERGED is merged, with its head branch, and reads no comments',
    () async {
      final read = await fetch(
        _view(state: 'MERGED', mergedAt: '2026-12-11T12:00:00Z'),
      );

      final pull = (read.result as Ok<PrReviewSnapshot, String>).data;
      expect(pull.state, PullRequestState.merged);
      expect(pull.headBranch, 'feat/pr-merged-state');
      expect(pull.comments, isEmpty);
      expect(read.calls, hasLength(1));
      expect(
        read.calls.single,
        contains('state,mergedAt,author,headRefName,comments'),
      );
    },
  );

  test('CLOSED without mergedAt is closed, not merged', () async {
    final read = await fetch(_view(state: 'CLOSED'));

    final pull = (read.result as Ok<PrReviewSnapshot, String>).data;
    expect(pull.state, PullRequestState.closed);
    expect(read.calls, hasLength(1));
  });

  test('OPEN is open and still reads its review comments', () async {
    final read = await fetch(_view(state: 'OPEN'));

    final pull = (read.result as Ok<PrReviewSnapshot, String>).data;
    expect(pull.state, PullRequestState.open);
    expect(pull.comments.map((comment) => comment.id), ['line:11']);
    expect(read.calls, hasLength(3));
  });
}
