import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_check.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_live.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// The phase pill: draft grey, open green, merged brass, closed red.
extension PullRequestPhasePresentation on PullRequestPhase {
  String toLabel(AppLocalizations t) => switch (this) {
    .draft => t.prLivePhaseDraft,
    .open => t.prLivePhaseOpen,
    .merged => t.prLivePhaseMerged,
    .closed => t.prLivePhaseClosed,
  };

  CatalogTone get tone => switch (this) {
    .draft => .neutral,
    .open => .green,
    .merged => .brass,
    .closed => .red,
  };
}

/// The review pill; no decision shows no pill.
extension PullRequestReviewPresentation on PullRequestReview {
  String? toLabel(AppLocalizations t) => switch (this) {
    .none => null,
    .approved => t.prLiveReviewApproved,
    .changesRequested => t.prLiveReviewChangesRequested,
    .reviewRequired => t.prLiveReviewRequired,
  };

  CatalogTone get tone => switch (this) {
    .none => .neutral,
    .approved => .green,
    .changesRequested => .red,
    .reviewRequired => .brass,
  };
}

extension PullRequestCheckStatusPresentation on PullRequestCheckStatus {
  String toLabel(AppLocalizations t) => switch (this) {
    .queued => t.prLiveCheckQueued,
    .running => t.prLiveCheckRunning,
    .passed => t.prLiveCheckPassed,
    .failed => t.prLiveCheckFailed,
    .skipped => t.prLiveCheckSkipped,
  };

  IconData get icon => switch (this) {
    .queued => Icons.schedule_rounded,
    .running => Icons.autorenew_rounded,
    .passed => Icons.check_circle_rounded,
    .failed => Icons.cancel_rounded,
    .skipped => Icons.remove_circle_outline_rounded,
  };

  CatalogTone get tone => switch (this) {
    .queued || .running => .brass,
    .passed => .green,
    .failed => .red,
    .skipped => .faint,
  };
}

extension PullRequestLivePresentation on PullRequestLive {
  /// «3 ✓ · 1 en curso · 1 ✗», or «Sin checks».
  String toChecksSummary(AppLocalizations t) {
    final parts = [
      if (passedCount > 0) t.prLiveChecksPassed(passedCount),
      if (pendingCount > 0) t.prLiveChecksPending(pendingCount),
      if (failedCount > 0) t.prLiveChecksFailed(failedCount),
      if (skippedCount > 0) t.prLiveChecksSkipped(skippedCount),
    ];
    return parts.isEmpty ? t.prLiveNoChecks : parts.join(' · ');
  }

  bool get hasChecks => checks.isNotEmpty;
}

extension PullRequestCheckPresentation on PullRequestCheck {
  /// How long it ran, measured at the last answer from `gh`; empty when it
  /// has not started.
  String toElapsedLabel(AppLocalizations t, DateTime checkedAt) =>
      switch (elapsedAt(checkedAt)) {
        final elapsed? => elapsed.inMilliseconds.toDurationLabel(t),
        null => '',
      };

  bool get hasPage => url.isNotEmpty;
}
