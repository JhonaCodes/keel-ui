import 'dart:async';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';
import 'dart:io';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/repository/automode_repository.dart';

import 'package:flutter/widgets.dart' show Locale;
import 'package:keel_core/integrations/git_worktree/git_worktree.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/shared/shared.dart';
import 'package:logger_rs/logger_rs.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_locale.dart';
import 'package:keel_ui/src/modules/agents/model/github_ref.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_comment.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_notice.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch_state.dart';
import 'package:keel_ui/src/modules/projects/model/review/pull_request_state.dart';
import 'package:keel_ui/src/modules/projects/repository/pr_review_github_repository.dart';
import 'package:keel_ui/src/modules/projects/repository/pr_review_watch_repository.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';

/// Keel watching the pull requests its sessions opened, while the app runs:
/// new review comments (CodeRabbit, any bot, any person) go to the session
/// as a message asking it to attend them with the `github-pr-feedback`
/// skill. Keel itself never writes to GitHub; the session does, following
/// the skill.
class PrReviewWatchViewModel extends ViewModel<PrReviewWatchState> {
  PrReviewWatchViewModel() : super(const PrReviewWatchState());

  final _github = const PrReviewGithubRepository();
  final _store = PrReviewWatchRepository();

  Timer? _timer;
  bool _isChecking = false;

  static const checkInterval = Duration(minutes: 3);
  static const firstCheckDelay = Duration(minutes: 1);

  /// A pull request named longer ago than this when Keel first sees it was
  /// not opened just now: its existing comments are taken as already seen,
  /// so an old session is not flooded on the first start.
  static const freshPullRequestWindow = Duration(minutes: 30);

  @override
  void init() {}

  /// Starts watching. Main window only: sub-windows have no store.
  Future<void> start() async {
    if (_timer != null) return;
    _timer = Timer.periodic(checkInterval, (_) => unawaited(checkAll()));
    final saved = await _store.load();
    transformState(
      (state) => state.copyWith(
        watches: {for (final watch in saved) watch.sessionId: watch},
      ),
    );
    Timer(firstCheckDelay, () => unawaited(checkAll()));
  }

  /// The owner closed the notice in the thread of [sessionId].
  Future<void> dismissNotice(String sessionId) async {
    final watch = data.watches[sessionId];
    if (watch == null) return;
    await _save(watch.copyWith(clearNotice: true));
  }

  Future<void> checkAll() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      switch (await _github.ownLogin()) {
        case Ok(data: final login):
          await _checkSessions(login);
        case Err(:final error):
          Log.w('pr review watch: skipped, $error');
      }
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _checkSessions(String login) async {
    final projects = ProjectsService.instance.notifier.data.projects;
    final rules = AutomodeRepository();
    final watchers = {
      for (final w in await rules.loadWatchers()) w.id: w.keelProjectId,
    };
    final tickets = (await rules.loadTickets()).where(
      (t) => t.status == AutomodeTicketStatus.started,
    );
    for (final project in projects) {
      for (final session in project.sessions) {
        final watch = _watchOf(project.id, session);
        if (watch == null || watch.isClosed) continue;
        final ticket = tickets
            .where(
              (t) =>
                  watchers[t.watcherId] == project.id &&
                  t.startedAt != null &&
                  !session.createdAt.isBefore(t.startedAt!) &&
                  session.request.startsWith('${t.key} — '),
            )
            .firstOrNull;
        if (ticket != null) {
          final receiptKey = 'desktop_pr_review_request_${session.id}';
          final kept = await KeelStore.instance!.get(receiptKey);
          if (kept?['url'] != watch.pullRequestUrl) {
            var remote = project.cloneUrl;
            if (remote.isEmpty && project.workingDirectory.isNotEmpty) {
              final origin = await Process.run('git', [
                '-C',
                project.workingDirectory,
                'remote',
                'get-url',
                'origin',
              ]);
              if (origin.exitCode == 0) {
                remote = origin.stdout.toString().trim();
              }
            }
            final repo = RegExp(
              r'^(?:https://github\.com/|git@github\.com:|ssh://git@github\.com/)([\w.-]+/[\w.-]+?)(?:\.git)?/?$',
              caseSensitive: false,
            ).firstMatch(remote)?.group(1);
            final ref = GithubRef.tryParse(watch.pullRequestUrl);
            if (ref != null &&
                repo?.toLowerCase() ==
                    '${ref.owner}/${ref.repo}'.toLowerCase()) {
              final sent = await _github.requestAutomodeReview(
                ref,
                ticket.key,
                login,
              );
              switch (sent) {
                case Ok():
                  await AutomodeService.instance.notifier.reviewStatus(
                    ticket.id,
                    'Review requested',
                  );
                  await KeelStore.instance!.put(receiptKey, {
                    'url': watch.pullRequestUrl,
                  });
                case Err(:final error):
                  await AutomodeService.instance.notifier.reviewStatus(
                    ticket.id,
                    'Review blocked · $error',
                  );
                  Log.w('Automode: $error');
              }
            } else {
              await AutomodeService.instance.notifier.reviewStatus(
                ticket.id,
                'Review blocked · PR repository mismatch',
              );
            }
          }
        }
        await _check(project, watch, login);
      }
    }
  }

  /// The watch of [session]'s pull request: the one kept, or a new one when
  /// the session named a pull request for the first time (or a new one).
  PrReviewWatch? _watchOf(String projectId, Session session) {
    final named = _pullRequestOf(session);
    if (named == null) return null;
    final kept = data.watches[session.id];
    if (kept != null && kept.pullRequestUrl == named.url) return kept;
    final now = DateTime.now();
    final isFresh = now.difference(named.at) <= freshPullRequestWindow;
    return PrReviewWatch(
      sessionId: session.id,
      projectId: projectId,
      pullRequestUrl: named.url,
      pullRequestNumber: named.number,
      since: isFresh ? named.at : now,
    );
  }

  /// The last pull request an agent of [session] named, and when: the one
  /// the session opened. What the owner pasted does not count.
  ({int number, String url, DateTime at})? _pullRequestOf(Session session) {
    for (final message in session.messages.reversed) {
      if (message.role != ChatRole.assistant) continue;
      if (lastPullRequestIn(message.text) case final pr?) {
        return (number: pr.number, url: pr.url, at: message.timestamp);
      }
    }
    return null;
  }

  Future<void> _check(
    Project project,
    PrReviewWatch watch,
    String login,
  ) async {
    final ref = GithubRef.tryParse(watch.pullRequestUrl);
    if (ref == null) return;
    switch (await _github.fetch(ref)) {
      case Err(:final error):
        Log.w('pr review watch: ${watch.pullRequestUrl} not read, $error');
      case Ok(data: final pull) when pull.state == PullRequestState.merged:
        await _closeMerged(project, watch, pull.headBranch);
      case Ok(data: final pull)
          when !pull.state.isOpen ||
              pull.author.toLowerCase() != login.toLowerCase():
        await _save(watch.copyWith(state: PullRequestState.closed));
      case Ok(data: final pull):
        final unseen = watch.unseenOf(pull.comments, ownLogin: login);
        if (unseen.isEmpty) {
          if (data.watches[watch.sessionId] != watch) await _save(watch);
          return;
        }
        await _send(watch, unseen);
    }
  }

  /// The pull request was merged: the worktree of its head branch goes and
  /// the main worktree pulls, with keel-core's guards (nothing uncommitted
  /// or unpushed is touched). Merged and each step are kept: the closing
  /// card turns violet and lists them, and the watch never asks again.
  Future<void> _closeMerged(
    Project project,
    PrReviewWatch watch,
    String headBranch,
  ) async {
    final steps = await cleanupMergedBranch(
      repoDir: project.workingDirectory,
      branch: headBranch,
    );
    await _save(watch.copyWith(state: PullRequestState.merged, cleanup: steps));
  }

  /// Saves the ids as seen BEFORE sending: a send that fails loses the
  /// message, but a comment is never sent twice.
  Future<void> _send(PrReviewWatch watch, List<PrReviewComment> unseen) async {
    await _save(
      watch
          .withSeen(unseen.map((comment) => comment.id))
          .copyWith(
            notice: PrReviewNotice(
              number: watch.pullRequestNumber,
              count: unseen.length,
              sentAt: DateTime.now(),
            ),
          ),
    );
    final t = lookupAppLocalizations(_locale);
    final listed = unseen
        .map(
          (comment) =>
              '- ${comment.author}: ${comment.excerpt} — ${comment.url}',
        )
        .join('\n');
    await ProjectsService.instance.notifier.replyInSession(
      watch.projectId,
      watch.sessionId,
      t.prReviewSessionPrompt(
        unseen.length,
        watch.pullRequestNumber,
        watch.pullRequestUrl,
        listed,
      ),
    );
  }

  Future<void> _save(PrReviewWatch watch) async {
    transformState((state) => state.withWatch(watch));
    await _store.save(watch);
  }

  Locale get _locale =>
      localeForLanguageCode(SettingsService.instance.notifier.data.language) ??
      const Locale('en');

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

mixin PrReviewWatchService {
  static final ReactiveNotifier<PrReviewWatchViewModel> instance =
      ReactiveNotifier<PrReviewWatchViewModel>(PrReviewWatchViewModel.new);
}
