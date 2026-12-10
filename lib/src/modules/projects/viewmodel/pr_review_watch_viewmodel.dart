import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:keel_core/modules/agents/model/chat_message.dart';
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
    for (final project in projects) {
      for (final session in project.sessions) {
        final watch = _watchOf(project.id, session);
        if (watch == null || watch.isClosed) continue;
        await _check(watch, login);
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

  Future<void> _check(PrReviewWatch watch, String login) async {
    final ref = GithubRef.tryParse(watch.pullRequestUrl);
    if (ref == null) return;
    switch (await _github.fetch(ref)) {
      case Err(:final error):
        Log.w('pr review watch: ${watch.pullRequestUrl} not read, $error');
      case Ok(data: final pull)
          when !pull.isOpen || pull.author.toLowerCase() != login.toLowerCase():
        await _save(watch.copyWith(isClosed: true));
      case Ok(data: final pull):
        final unseen = watch.unseenOf(pull.comments, ownLogin: login);
        if (unseen.isEmpty) {
          if (data.watches[watch.sessionId] != watch) await _save(watch);
          return;
        }
        await _send(watch, unseen);
    }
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
