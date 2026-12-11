import 'dart:convert';

import 'package:keel_core/integrations/github_repo/github_repo.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/modules/agents/model/github_ref.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_comment.dart';
import 'package:keel_ui/src/modules/projects/model/review/pull_request_state.dart';

/// A pull request as the review watcher needs it: open, merged or closed,
/// who opened it, its head branch (where the session's worktree is) and
/// every review comment on it so far. A pull request that is no longer
/// open comes without comments: nothing reads them anymore.
typedef PrReviewSnapshot = ({
  PullRequestState state,
  String author,
  String headBranch,
  List<PrReviewComment> comments,
});

/// Reads a pull request's review comments with `gh`, read only: line
/// comments (`pulls/{n}/comments`), reviews with findings
/// (`pulls/{n}/reviews`) and conversation comments (`gh pr view`).
class PrReviewGithubRepository {
  const PrReviewGithubRepository({this.command = GithubRepo.run});

  final RepoCommand command;

  /// Reviews that carry findings. An approval is not a finding, and a
  /// `COMMENTED` review without a body only groups line comments that are
  /// already read one by one.
  static const _reviewStatesWithFindings = {'CHANGES_REQUESTED', 'COMMENTED'};
  static const _changesRequested = 'CHANGES_REQUESTED';

  static const _lineJq =
      '.[] | {id: (.id | tostring), author: .user.login, url: .html_url, '
      'body: .body, createdAt: .created_at} | @json';
  static const _reviewJq =
      '.[] | {id: (.id | tostring), author: .user.login, url: .html_url, '
      'body: .body, state: .state, createdAt: .submitted_at} | @json';

  Future<Result<String, String>> ownLogin() =>
      GithubRepo.signedInOwner(command: command);

  /// Retry-safe even if the app stopped after GitHub accepted the comment.
  Future<Result<void, String>> requestAutomodeReview(
    GithubRef ref,
    String ticket,
    String login,
  ) async {
    final repo = '${ref.owner}/${ref.repo}';
    final pr = await command('gh', [
      'pr',
      'view',
      '${ref.number}',
      '--repo',
      repo,
      '--json',
      'state,isDraft,title,author',
    ]);
    if (pr.exitCode != 0) return Err('Cannot inspect the PR');
    final info = jsonDecode(pr.output) as Map;
    if (info['state'] != 'OPEN' ||
        info['author']?['login'] != login ||
        !RegExp(
          '(?<![A-Za-z0-9])${RegExp.escape(ticket)}(?![A-Za-z0-9])',
        ).hasMatch(info['title'] as String)) {
      return Err(
        'Expected an open reviewable PR owned by this account for $ticket',
      );
    }
    if (info['isDraft'] == true) {
      final ready = await command('gh', [
        'pr',
        'ready',
        '${ref.number}',
        '--repo',
        repo,
      ]);
      if (ready.exitCode != 0) {
        return Err('Could not mark the PR ready for review');
      }
    }
    final path = 'repos/$repo/issues/${ref.number}/comments';
    const marker = '<!-- keel-automode-request-review -->';
    final comments = await command('gh', [
      'api',
      '--paginate',
      '--slurp',
      path,
    ]);
    if (comments.exitCode != 0) return Err('Cannot inspect review requests');
    for (final comment in (jsonDecode(comments.output) as List).expand(
      (page) => page as List,
    )) {
      if (comment['user']?['login'] == login &&
          (comment['body'] as String).contains(marker)) {
        return Ok(null);
      }
    }
    final sent = await command('gh', [
      'api',
      path,
      '-f',
      'body=@coderabbitai review\n\n$marker',
    ]);
    if (sent.exitCode != 0 || (jsonDecode(sent.output) as Map)['id'] is! int) {
      return Err('Missing review-request receipt');
    }
    return Ok(null);
  }

  Future<Result<PrReviewSnapshot, String>> fetch(GithubRef ref) async {
    final repo = '${ref.owner}/${ref.repo}';
    final view = await command('gh', [
      'pr',
      'view',
      '${ref.number}',
      '--repo',
      repo,
      '--json',
      'state,mergedAt,author,headRefName,comments',
    ]);
    if (view.exitCode != 0) return Err('gh pr view failed: ${view.output}');
    final Map<String, dynamic> pull;
    final PullRequestState state;
    final String author;
    try {
      pull = jsonDecode(view.output) as Map<String, dynamic>;
      state = PullRequestState.fromGh(
        pull['state'] as String,
        mergedAt: pull['mergedAt'] as String?,
      );
      author = (pull['author'] as Map<String, dynamic>)['login'] as String;
    } on FormatException catch (error) {
      return Err('gh answered something that is not JSON: ${error.message}');
    } on TypeError catch (error) {
      return Err('gh answered an unexpected shape: $error');
    }
    final headBranch = pull['headRefName'] as String? ?? '';
    if (!state.isOpen) {
      return Ok((
        state: state,
        author: author,
        headBranch: headBranch,
        comments: const <PrReviewComment>[],
      ));
    }
    final pulls = 'repos/$repo/pulls/${ref.number}';
    final lines = await command('gh', [
      'api',
      '--paginate',
      '$pulls/comments',
      '--jq',
      _lineJq,
    ]);
    if (lines.exitCode != 0) {
      return Err('gh api comments failed: ${lines.output}');
    }
    final reviews = await command('gh', [
      'api',
      '--paginate',
      '$pulls/reviews',
      '--jq',
      _reviewJq,
    ]);
    if (reviews.exitCode != 0) {
      return Err('gh api reviews failed: ${reviews.output}');
    }
    try {
      return Ok((
        state: state,
        author: author,
        headBranch: headBranch,
        comments: [
          ..._lineCommentsOf(lines.output),
          ..._reviewsOf(reviews.output),
          ..._conversationOf(pull['comments'] as List),
        ],
      ));
    } on FormatException catch (error) {
      return Err('gh answered something that is not JSON: ${error.message}');
    } on TypeError catch (error) {
      return Err('gh answered an unexpected shape: $error');
    }
  }

  Iterable<Map<String, dynamic>> _jsonLines(String output) => output
      .split('\n')
      .where((line) => line.trim().isNotEmpty)
      .map((line) => jsonDecode(line) as Map<String, dynamic>);

  Iterable<PrReviewComment> _lineCommentsOf(String output) => _jsonLines(
    output,
  ).map((json) => _commentOf(json, source: PrReviewComment.lineSource));

  Iterable<PrReviewComment> _reviewsOf(String output) => _jsonLines(output)
      .where((json) {
        final state = json['state'] as String;
        final body = (json['body'] as String? ?? '').trim();
        return state == _changesRequested ||
            (_reviewStatesWithFindings.contains(state) && body.isNotEmpty);
      })
      .map((json) => _commentOf(json, source: PrReviewComment.reviewSource));

  Iterable<PrReviewComment> _conversationOf(List<dynamic> comments) =>
      comments.cast<Map<String, dynamic>>().map(
        (json) => PrReviewComment(
          id: '${PrReviewComment.issueSource}:${json['id']}',
          author: (json['author'] as Map<String, dynamic>)['login'] as String,
          url: json['url'] as String,
          excerpt: PrReviewComment.excerptOf(json['body'] as String),
          createdAt: DateTime.parse(json['createdAt'] as String),
        ),
      );

  PrReviewComment _commentOf(
    Map<String, dynamic> json, {
    required String source,
  }) => PrReviewComment(
    id: '$source:${json['id']}',
    author: json['author'] as String,
    url: json['url'] as String,
    excerpt: PrReviewComment.excerptOf(json['body'] as String? ?? ''),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
