import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_notice.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch_state.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/pr_review_watch_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// «PR #786: 3 comentarios nuevos de revisión, la sesión los está
/// atendiendo», in the thread of the session Keel sent them to, until the
/// owner closes it.
class PrReviewNoticeBar extends StatelessWidget {
  const PrReviewNoticeBar({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<PrReviewWatchViewModel, PrReviewWatchState>(
        viewmodel: PrReviewWatchService.instance.notifier,
        build: (state, viewmodel, keep) => switch (state.noticeOf(sessionId)) {
          final notice? => _PrReviewNoticeRow(
            notice: notice,
            onDismiss: () => viewmodel.dismissNotice(sessionId),
          ),
          null => const SizedBox.shrink(),
        },
      );
}

class _PrReviewNoticeRow extends StatelessWidget {
  const _PrReviewNoticeRow({required this.notice, required this.onDismiss});

  final PrReviewNotice notice;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: ThreadNoticeBox(
              text: t.prReviewNotice(notice.number, notice.count),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            tooltip: t.prReviewNoticeDismiss,
            icon: const Icon(Icons.close_rounded, size: 14),
            color: AppColors.inkSoft,
            style: IconButton.styleFrom(
              shape: AppRadius.control.smoothBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
