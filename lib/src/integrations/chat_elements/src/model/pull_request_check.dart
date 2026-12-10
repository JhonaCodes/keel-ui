/// Where a pull request check is, as GitHub Actions shows it.
enum PullRequestCheckStatus {
  queued,
  running,
  passed,
  failed,
  skipped;

  bool get isPending => this == queued || this == running;

  static const _failedConclusions = {
    'FAILURE',
    'TIMED_OUT',
    'CANCELLED',
    'ACTION_REQUIRED',
    'STARTUP_FAILURE',
    'ERROR',
  };
  static const _skippedConclusions = {'SKIPPED', 'NEUTRAL', 'STALE'};

  /// A `CheckRun` of `statusCheckRollup`: its [status] while it runs, its
  /// [conclusion] once it is `COMPLETED`.
  static PullRequestCheckStatus ofCheckRun(String status, String conclusion) =>
      switch (status) {
        'COMPLETED' when conclusion == 'SUCCESS' => passed,
        'COMPLETED' when _failedConclusions.contains(conclusion) => failed,
        'COMPLETED' when _skippedConclusions.contains(conclusion) => skipped,
        'COMPLETED' => skipped,
        'IN_PROGRESS' => running,
        _ => queued,
      };

  /// A commit `StatusContext` of `statusCheckRollup`, by its [state].
  static PullRequestCheckStatus ofStatusContext(String state) =>
      switch (state) {
        'SUCCESS' => passed,
        'FAILURE' || 'ERROR' => failed,
        'PENDING' || 'EXPECTED' => running,
        _ => queued,
      };
}

/// One check of a pull request: its name, where it is, when it started and
/// ended, and the page that shows it.
class PullRequestCheck {
  const PullRequestCheck({
    required this.name,
    required this.status,
    required this.url,
    this.startedAt,
    this.completedAt,
  });

  final String name;
  final PullRequestCheckStatus status;
  final String url;
  final DateTime? startedAt;
  final DateTime? completedAt;

  /// GitHub writes the zero date for a check that has not started.
  static const _notStartedYear = 1;

  static const checkRunType = 'CheckRun';

  factory PullRequestCheck.fromRollup(Map<String, dynamic> json) =>
      switch (json['__typename']) {
        checkRunType => PullRequestCheck(
          name: json['name'] as String,
          status: PullRequestCheckStatus.ofCheckRun(
            json['status'] as String,
            json['conclusion'] as String? ?? '',
          ),
          url: json['detailsUrl'] as String? ?? '',
          startedAt: _dateOf(json['startedAt']),
          completedAt: _dateOf(json['completedAt']),
        ),
        _ => PullRequestCheck(
          name: json['context'] as String,
          status: PullRequestCheckStatus.ofStatusContext(
            json['state'] as String,
          ),
          url: json['targetUrl'] as String? ?? '',
          startedAt: _dateOf(json['startedAt']),
        ),
      };

  static DateTime? _dateOf(Object? value) => switch (value) {
    final String text => switch (DateTime.tryParse(text)) {
      final date? when date.year > _notStartedYear => date,
      _ => null,
    },
    _ => null,
  };

  /// How long it ran: up to [now] while it runs, up to its end once done.
  Duration? elapsedAt(DateTime now) => switch ((startedAt, completedAt)) {
    (final start?, final end?) => end.difference(start),
    (final start?, null) when status.isPending => now.difference(start),
    _ => null,
  };

  PullRequestCheck copyWith({
    String? name,
    PullRequestCheckStatus? status,
    String? url,
    DateTime? startedAt,
    DateTime? completedAt,
  }) => PullRequestCheck(
    name: name ?? this.name,
    status: status ?? this.status,
    url: url ?? this.url,
    startedAt: startedAt ?? this.startedAt,
    completedAt: completedAt ?? this.completedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PullRequestCheck &&
          name == other.name &&
          status == other.status &&
          url == other.url &&
          startedAt == other.startedAt &&
          completedAt == other.completedAt;

  @override
  int get hashCode => Object.hash(name, status, url, startedAt, completedAt);
}
