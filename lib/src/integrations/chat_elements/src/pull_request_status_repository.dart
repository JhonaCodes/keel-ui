import 'dart:convert';

import 'package:keel_core/integrations/github_repo/github_repo.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_live.dart';
import 'package:keel_ui/src/modules/agents/model/github_ref.dart';

/// Reads a pull request's live state with `gh pr view`, read only.
class PullRequestStatusRepository {
  const PullRequestStatusRepository({this.command = GithubRepo.run});

  final RepoCommand command;

  static const _fields =
      'state,isDraft,reviewDecision,mergeable,statusCheckRollup,url';

  Future<Result<PullRequestLive, String>> fetch(GithubRef ref) async {
    final answer = await command('gh', [
      'pr',
      'view',
      '${ref.number}',
      '--repo',
      '${ref.owner}/${ref.repo}',
      '--json',
      _fields,
    ]);
    if (answer.exitCode != 0) return Err(answer.output);
    try {
      return Ok(
        PullRequestLive.fromGh(
          jsonDecode(answer.output) as Map<String, dynamic>,
          checkedAt: DateTime.now(),
        ),
      );
    } on FormatException catch (error) {
      return Err('gh answered something that is not JSON: ${error.message}');
    } on TypeError catch (error) {
      return Err('gh answered an unexpected shape: $error');
    }
  }
}
