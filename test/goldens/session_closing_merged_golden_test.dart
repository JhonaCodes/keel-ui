import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/integrations/git_worktree/git_worktree.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_factor.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_item.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_kpi.dart';
import 'package:keel_ui/src/modules/projects/model/closing/session_closing_summary.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';
import 'package:keel_ui/src/modules/projects/model/review/pull_request_state.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/confidence_gauge_painter.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/session_closing_card.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/session_closing_presentation.dart';

/// The closing card of a session whose pull request was merged: every green
/// accent (ring, edge, checks, confidence bars) turns violet and «Open PR»
/// becomes «Merged». Open and closed-without-merge stay green.
final _productFont = File(
  '/System/Library/Fonts/Supplemental/Arial Unicode.ttf',
);

const _summary = SessionClosingSummary(
  tone: SessionClosingTone.ready,
  title: 'CON-2798',
  projectName: 'keel-ui',
  workflowName: 'keel-rapido',
  agentCount: 3,
  durationMs: 2280000,
  pullRequest: (number: 812, url: 'https://github.com/o/r/pull/812'),
  confidence: 92,
  factors: [
    ClosingFactor(kind: ClosingFactorKind.tests, score: 1),
    ClosingFactor(kind: ClosingFactorKind.audit, score: 1),
  ],
  done: [
    ClosingItem(
      mark: ClosingMark.done,
      text: 'Merged pull requests turn the card violet',
      why: 'the watcher reads state and mergedAt',
    ),
  ],
  kpis: [
    ClosingKpi(kind: ClosingKpiKind.testsPassing, value: '12', label: 'unit'),
  ],
);

PrReviewWatch _watch(
  PullRequestState state, {
  List<MergedCleanupStep> cleanup = const [],
}) => PrReviewWatch(
  sessionId: 's1',
  projectId: 'p1',
  pullRequestUrl: 'https://github.com/o/r/pull/812',
  pullRequestNumber: 812,
  since: DateTime.utc(2026, 12, 11),
  state: state,
  cleanup: cleanup,
);

const _cleanup = [
  MergedCleanupStep(
    kind: MergedCleanupStepKind.removeWorktree,
    result: WorktreeStepResult.ok,
    detail: '/work/keel-ui-pr-merged',
  ),
  MergedCleanupStep(
    kind: MergedCleanupStepKind.pullMain,
    result: WorktreeStepResult.ok,
    detail: '/work/keel-ui · main',
  ),
  MergedCleanupStep(
    kind: MergedCleanupStepKind.deleteBranch,
    result: WorktreeStepResult.skipped,
    reason: MergedCleanupReason.notMerged,
    detail: 'feat/pr-merged-state',
  ),
];

Future<void> _pumpCard(WidgetTester tester, PrReviewWatch? watch) async {
  tester.view.physicalSize = const Size(900, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final theme = buildAppTheme();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'GoldenArial'),
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SessionClosingCard(
            summary: _summary.withWatch(watch),
            projectId: 'p1',
            sessionId: 's1',
          ),
        ),
      ),
    ),
  );
}

/// The four accents the owner reads at a glance.
({Color ring, Color check, Color bar, Color badge}) _accents(
  WidgetTester tester,
) {
  final ring = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<ConfidenceGaugePainter>()
      .single;
  final button = tester.widget<FilledButton>(find.byType(FilledButton));
  return (
    ring: ring.color,
    // The first ✓ is the «what was done» item; the cleanup lines come after.
    check: tester.widget<Text>(find.text('✓').first).style!.color!,
    bar: tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .first
        .color!,
    badge: button.style!.backgroundColor!.resolve({})!,
  );
}

void main() {
  setUpAll(() async {
    if (!await _productFont.exists()) return;
    final bytes = ByteData.sublistView(await _productFont.readAsBytes());
    for (final family in ['GoldenArial', 'monospace', AppFonts.mono]) {
      await (FontLoader(family)..addFont(Future.value(bytes))).load();
    }
  });

  testWidgets('a merged pull request paints the card violet and says Merged', (
    tester,
  ) async {
    await _pumpCard(tester, _watch(PullRequestState.merged, cleanup: _cleanup));

    final accents = _accents(tester);
    expect(accents.ring, AppColors.merged);
    expect(accents.check, AppColors.merged);
    expect(accents.bar, AppColors.merged);
    expect(accents.badge, AppColors.merged);
    expect(find.text('Merged'), findsOneWidget);
    expect(find.text('Open PR'), findsNothing);

    if (_productFont.existsSync()) {
      await expectLater(
        // The whole app, so the card sits on the dark ground it lives on: the
        // card alone is translucent and reads as white.
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/session_closing_merged.png'),
      );
    }
  });

  for (final watch in [
    _watch(PullRequestState.open),
    _watch(PullRequestState.closed),
    null,
  ]) {
    testWidgets(
      '${watch?.state.name ?? 'unwatched'} stays green with Open PR',
      (tester) async {
        await _pumpCard(tester, watch);

        final accents = _accents(tester);
        expect(accents.ring, AppColors.added);
        expect(accents.check, AppColors.added);
        expect(accents.bar, AppColors.added);
        expect(accents.badge, isNot(AppColors.merged));
        expect(find.text('Open PR'), findsOneWidget);
        expect(find.text('Merged'), findsNothing);
      },
    );
  }
}
