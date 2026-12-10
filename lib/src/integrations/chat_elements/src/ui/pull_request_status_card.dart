import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_check.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_live.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_status_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/pull_request_status_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/pull_request_status_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_icon.dart';
import 'package:keel_ui/src/modules/agents/model/github_ref.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// A pull request named in a chat, live as GitHub Actions shows it: its
/// phase, the review decision and a one-line summary of its checks
/// («3 ✓ · 1 en curso · 1 ✗»). Open, it lists every check with how long it
/// ran; a click opens the check.
///
/// It asks for the state while it is on screen, and again every 30 s only
/// while checks are running ([PullRequestStatusViewModel]).
class PullRequestStatusCard extends StatefulWidget {
  const PullRequestStatusCard({super.key, required this.ref});

  final GithubRef ref;

  @override
  State<PullRequestStatusCard> createState() => _PullRequestStatusCardState();
}

class _PullRequestStatusCardState extends State<PullRequestStatusCard> {
  @override
  void initState() {
    super.initState();
    PullRequestStatusService.instance.notifier.watch(widget.ref);
  }

  @override
  void didUpdateWidget(PullRequestStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ref == widget.ref) return;
    PullRequestStatusService.instance.notifier
      ..unwatch(oldWidget.ref)
      ..watch(widget.ref);
  }

  @override
  void dispose() {
    PullRequestStatusService.instance.notifier.unwatch(widget.ref);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<
        PullRequestStatusViewModel,
        PullRequestStatusState
      >(
        viewmodel: PullRequestStatusService.instance.notifier,
        build: (state, viewmodel, keep) => _PullRequestStatusBody(
          ref: widget.ref,
          live: state.live[widget.ref.url],
          error: state.errors[widget.ref.url],
          isExpanded: state.isExpanded(widget.ref.url),
          onToggle: () => viewmodel.toggle(widget.ref.url),
        ),
      );
}

class _PullRequestStatusBody extends StatelessWidget {
  const _PullRequestStatusBody({
    required this.ref,
    required this.live,
    required this.error,
    required this.isExpanded,
    required this.onToggle,
  });

  final GithubRef ref;
  final PullRequestLive? live;
  final String? error;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: ShapeDecoration(
        color: AppColors.panel,
        shape: AppRadius.control.smoothBorder(
          side: const BorderSide(color: AppColors.rule),
        ),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 6,
        children: [
          _PullRequestHeader(ref: ref, live: live),
          switch (live) {
            final pull? => _ChecksSummaryRow(
              pull: pull,
              isExpanded: isExpanded,
              onToggle: onToggle,
            ),
            null => _StatusLine(hasError: error != null),
          },
          if (live case final pull? when isExpanded && pull.hasChecks)
            ...pull.checks.map(
              (check) => _CheckRow(check: check, checkedAt: pull.checkedAt),
            ),
        ],
      ),
    ),
  );
}

class _PullRequestHeader extends StatelessWidget {
  const _PullRequestHeader({required this.ref, required this.live});

  final GithubRef ref;
  final PullRequestLive? live;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      children: [
        const ToolIcon(name: 'github', server: 'github', size: 20),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: t.githubRefPull(ref.number),
                  style: const TextStyle(fontWeight: .w600),
                ),
                TextSpan(
                  text: '  ${ref.owner}/${ref.repo}',
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
              ],
            ),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
          ),
        ),
        if (live case final pull?) ...[
          CatalogPill(label: pull.phase.toLabel(t), tone: pull.phase.tone),
          if (pull.review.toLabel(t) case final review?)
            CatalogPill(label: review, tone: pull.review.tone),
          if (pull.hasConflicts)
            CatalogPill(label: t.prLiveConflicts, tone: .red),
        ],
        OutlinedButton(
          onPressed: () => openExternalUrl(ref.url),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.userBubbleBorder),
            minimumSize: const Size(0, 28),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: AppRadius.control.smoothBorder(),
            textStyle: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 11.5,
              fontWeight: .w600,
            ),
          ),
          child: Text(t.buttonOpen, maxLines: 1, softWrap: false),
        ),
      ],
    );
  }
}

/// Before the first answer: «Leyendo estado…», or that it could not be read.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.hasError});

  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Text(
      hasError ? t.prLiveUnavailable : t.prLiveLoading,
      maxLines: 1,
      overflow: .ellipsis,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    );
  }
}

/// «3 ✓ · 1 en curso · 1 ✗»: a click shows or hides every check.
class _ChecksSummaryRow extends StatelessWidget {
  const _ChecksSummaryRow({
    required this.pull,
    required this.isExpanded,
    required this.onToggle,
  });

  final PullRequestLive pull;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return InkWell(
      onTap: pull.hasChecks ? onToggle : null,
      customBorder: AppRadius.control.smoothBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          spacing: 6,
          children: [
            if (pull.pendingCount > 0) const _RunningSpinner(),
            Expanded(
              child: Text(
                pull.toChecksSummary(t),
                maxLines: 1,
                overflow: .ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
              ),
            ),
            if (pull.hasChecks)
              Icon(
                isExpanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 16,
                color: AppColors.inkSoft,
              ),
          ],
        ),
      ),
    );
  }
}

/// One check: its state, its name and how long it ran. A click opens it.
class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.checkedAt});

  final PullRequestCheck check;
  final DateTime checkedAt;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Tooltip(
      message: check.status.toLabel(t),
      child: InkWell(
        onTap: check.hasPage ? () => openExternalUrl(check.url) : null,
        customBorder: AppRadius.control.smoothBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Row(
            spacing: 8,
            children: [
              _CheckStatusIcon(status: check.status),
              Expanded(
                child: Text(
                  check.name,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
                ),
              ),
              Text(
                check.toElapsedLabel(t, checkedAt),
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 10.5,
                  fontWeight: AppWeights.secondary,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckStatusIcon extends StatelessWidget {
  const _CheckStatusIcon({required this.status});

  final PullRequestCheckStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    .running => const _RunningSpinner(),
    _ => Icon(status.icon, size: 13, color: status.tone.color),
  };
}

class _RunningSpinner extends StatelessWidget {
  const _RunningSpinner();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 11,
    child: CircularProgressIndicator(
      strokeWidth: 1.6,
      color: AppColors.brass,
      backgroundColor: AppColors.brassDeep,
    ),
  );
}
