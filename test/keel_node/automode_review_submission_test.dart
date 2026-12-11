import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/modules/agents/model/github_ref.dart';
import 'package:keel_ui/src/modules/projects/repository/pr_review_github_repository.dart';

void main() {
  test(
    'a ready, owned, ticket-matched PR receives one explicit review request after retry',
    () async {
      final ref = GithubRef.tryParse('https://github.com/owner/repo/pull/14')!;
      var draft = true, requests = 0, promotions = 0;
      final comments = <Map>[];
      final repo = PrReviewGithubRepository(
        command: (exe, args, {workingDirectory}) async {
          if (args.contains('view')) {
            return (
              exitCode: 0,
              output: jsonEncode({
                'state': 'OPEN',
                'isDraft': draft,
                'title': 'DEV-1 fix',
                'author': {'login': 'dev'},
              }),
            );
          }
          if (args.contains('ready')) {
            promotions++;
            draft = false;
            return (exitCode: 0, output: 'ready');
          }
          if (args.contains('--paginate')) {
            return (exitCode: 0, output: jsonEncode([comments]));
          }
          final body = args.last.substring(5);
          expect(body, contains('@coderabbitai review'));
          comments.add({
            'body': body,
            'user': {'login': 'dev'},
          });
          requests++;
          return (exitCode: 0, output: '{"id":100}');
        },
      );
      final early = await repo.requestAutomodeReview(ref, 'DEV-9', 'dev');
      expect(early.isErr, true);
      expect(requests, 0);
      expect(promotions, 0);
      await repo.requestAutomodeReview(ref, 'DEV-1', 'dev');
      await repo.requestAutomodeReview(ref, 'DEV-1', 'dev');
      expect(requests, 1);
      expect(promotions, 1);
    },
  );
}
