import 'dart:async';

import 'package:logger_rs/logger_rs.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_status_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/pull_request_status_repository.dart';
import 'package:keel_ui/src/modules/agents/model/github_ref.dart';

/// The live state of the pull requests shown as cards in any chat, one
/// answer per URL shared by every card that shows it.
///
/// A card [watch]es its pull request while it is on screen and [unwatch]es
/// it when it leaves. While some watched pull request has checks running,
/// they are asked again every [pollInterval]; with none pending, nothing
/// runs.
class PullRequestStatusViewModel extends ViewModel<PullRequestStatusState> {
  PullRequestStatusViewModel() : super(const PullRequestStatusState());

  final _repository = const PullRequestStatusRepository();

  /// How many cards on screen show each pull request, and its reference.
  final Map<String, int> _watchers = {};
  final Map<String, GithubRef> _refs = {};
  final Set<String> _inFlight = {};
  Timer? _poll;

  static const pollInterval = Duration(seconds: 30);

  @override
  void init() {}

  void watch(GithubRef ref) {
    _watchers.update(ref.url, (count) => count + 1, ifAbsent: () => 1);
    _refs[ref.url] = ref;
    final known = data.live[ref.url];
    final isStale =
        known == null ||
        DateTime.now().difference(known.checkedAt) >= pollInterval;
    if (isStale) {
      unawaited(_fetch(ref));
      return;
    }
    _schedule();
  }

  void unwatch(GithubRef ref) {
    final count = (_watchers[ref.url] ?? 0) - 1;
    if (count <= 0) {
      _watchers.remove(ref.url);
    } else {
      _watchers[ref.url] = count;
    }
    _schedule();
  }

  void toggle(String url) => transformState((state) => state.toggled(url));

  Future<void> _fetch(GithubRef ref) async {
    if (!_inFlight.add(ref.url)) return;
    final answer = await _repository.fetch(ref);
    _inFlight.remove(ref.url);
    if (isDisposed) return;
    switch (answer) {
      case Ok(data: final pull):
        transformState((state) => state.withLive(ref.url, pull));
      case Err(:final error):
        Log.w('pull request status: ${ref.url} not read, $error');
        transformState((state) => state.withError(ref.url, error));
    }
    _schedule();
  }

  /// The watched pull requests with checks still running.
  Iterable<GithubRef> get _pending => _watchers.keys
      .where((url) => data.live[url]?.hasPendingChecks ?? false)
      .map((url) => _refs[url])
      .nonNulls;

  void _schedule() {
    if (_pending.isEmpty) {
      _poll?.cancel();
      _poll = null;
      return;
    }
    _poll ??= Timer.periodic(pollInterval, (_) {
      for (final ref in _pending) {
        unawaited(_fetch(ref));
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}

mixin PullRequestStatusService {
  static final ReactiveNotifier<PullRequestStatusViewModel> instance =
      ReactiveNotifier<PullRequestStatusViewModel>(
        PullRequestStatusViewModel.new,
      );
}
