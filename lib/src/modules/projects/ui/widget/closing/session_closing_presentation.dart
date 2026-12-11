import 'package:flutter/material.dart';
import 'package:keel_core/integrations/git_worktree/git_worktree.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_blocker.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_chip.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_factor.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_item.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_kpi.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_touch.dart';
import 'package:keel_ui/src/modules/projects/model/closing/session_closing_summary.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch.dart';

/// Los tonos de la tarjeta de cierre, derivados de [AppColors].
abstract final class ClosingTones {
  static final readyEdge = AppColors.added.withValues(alpha: 0.45);
  static final blockedEdge = AppColors.removed.withValues(alpha: 0.5);
  static final readyWashTop = AppColors.added.withValues(alpha: 0.08);
  static final readyWashBottom = AppColors.added.withValues(alpha: 0.01);
  static final blockedWashTop = AppColors.removed.withValues(alpha: 0.09);
  static final blockedWashBottom = AppColors.removed.withValues(alpha: 0.01);
  static final mergedEdge = AppColors.merged.withValues(alpha: 0.45);
  static final mergedWashTop = AppColors.merged.withValues(alpha: 0.08);
  static final mergedWashBottom = AppColors.merged.withValues(alpha: 0.01);
  static final blockWash = AppColors.removed.withValues(alpha: 0.06);
  static final gaugeTrack = AppColors.raise;
  static final chipText = AppColors.ink.withValues(alpha: 0.85);
}

extension SessionClosingSummaryPresentation on SessionClosingSummary {
  /// La tarjeta con lo que sabe el vigilante del PR: mergeado (violeta) y la
  /// limpieza del worktree. Abierto, cerrado sin merge o sin vigilar, igual
  /// que siempre.
  SessionClosingSummary withWatch(PrReviewWatch? watch) => copyWith(
    isMerged: watch?.isMerged ?? false,
    cleanup: watch?.cleanup ?? const [],
  );

  /// El color de lo que salió bien: verde, o violeta si el PR ya entró.
  Color get accent => switch (isMerged) {
    true => AppColors.merged,
    false => AppColors.added,
  };

  Color get edge => switch ((isReady, isMerged)) {
    (true, true) => ClosingTones.mergedEdge,
    (true, false) => ClosingTones.readyEdge,
    (false, _) => ClosingTones.blockedEdge,
  };

  List<Color> get wash => switch ((isReady, isMerged)) {
    (true, true) => [ClosingTones.mergedWashTop, ClosingTones.mergedWashBottom],
    (true, false) => [ClosingTones.readyWashTop, ClosingTones.readyWashBottom],
    (false, _) => [ClosingTones.blockedWashTop, ClosingTones.blockedWashBottom],
  };

  Color get gaugeColor => switch (isReady) {
    true => accent,
    false => AppColors.removed,
  };

  /// El botón del PR: latón para abrirlo, violeta cuando ya entró.
  Color get pullRequestButtonColor => switch (isMerged) {
    true => AppColors.merged,
    false => AppColors.brass,
  };

  Color get pullRequestButtonInk => switch (isMerged) {
    true => AppColors.onMerged,
    false => AppColors.onBrass,
  };

  /// «Open PR», o «Merged» cuando ya entró.
  String toPullRequestLabel(AppLocalizations t) => switch (isMerged) {
    true => t.closingMerged,
    false => t.closingOpenPr,
  };

  /// Los huecos que completan la fila de cuatro números de «Tests».
  int get kpiGaps => 4 - kpis.length;

  /// La confianza como fracción del anillo.
  double get confidenceShare => (confidence ?? 0) / 100;

  /// «87%».
  String get confidenceLabel => '${confidence ?? 0}%';

  Color get titleColor => isReady ? AppColors.ink : AppColors.errInk;

  /// «CON-2798 · listo para revisar», «CON-2801 · NO-GO · sin entregar».
  String toTitle(AppLocalizations t) => switch ((isReady, isNoGo)) {
    (true, _) => t.closingReadyTitle(title),
    (false, true) => t.closingNoGoTitle(title),
    (false, false) => t.closingBlockedTitle(title),
  };

  /// «#con-app · ticket-linear-a-pr · 4 agentes · 1 h 31 min · PR #812».
  String toSubtitle(AppLocalizations t) => [
    if (projectName.isNotEmpty) '#$projectName',
    if (workflowName.isNotEmpty) workflowName,
    if (agentCount > 0) t.closingAgents(agentCount),
    if (durationMs > 0) durationMs.toDurationLabel(t),
    switch (pullRequest) {
      (number: final number, url: _) => t.closingPullRequest(number),
      null => t.closingNoPullRequest,
    },
    if (stoppedAt.isNotEmpty) t.closingStoppedAt(stoppedAt),
  ].join(' · ');

  String toDoneTitle(AppLocalizations t) =>
      isReady ? t.closingDoneTitle : t.closingKeptTitle;

  String toNotDoneTitle(AppLocalizations t) =>
      isReady ? t.closingNotDoneTitle : t.closingNotDoneBlockedTitle;

  String toTouchedTitle(AppLocalizations t) =>
      hasFailingPath ? t.closingTouchedBrokeTitle : t.closingTouchedTitle;

  /// «Qué prueban: que …; que …».
  String toBehaviours(AppLocalizations t) =>
      t.closingTestedBehaviours(testedBehaviours.join('; '));

  /// La tarjeta en markdown, para pegarla donde se quiera.
  String toMarkdown(AppLocalizations t) => [
    '## ${toTitle(t)}',
    toSubtitle(t),
    if (confidence case final value?) '**${t.closingConfidence}: $value%**',
    if (blockers.isNotEmpty) ...[
      '',
      '### ${t.closingBlockersTitle}',
      ...blockers.map((blocker) => '- ${blocker.toMarkdown(t)}'),
    ],
    if (done.isNotEmpty) ...[
      '',
      '### ${toDoneTitle(t)}',
      ...done.map((item) => '- ${item.toMarkdown(t)}'),
    ],
    if (notDone.isNotEmpty) ...[
      '',
      '### ${toNotDoneTitle(t)}',
      ...notDone.map((item) => '- ${item.toMarkdown(t)}'),
    ],
    if (kpis.isNotEmpty) ...[
      '',
      '### ${t.closingTestsTitle}',
      ...kpis.map((kpi) => '- ${kpi.value} ${kpi.toLabel(t)}'),
      if (testedBehaviours.isNotEmpty) toBehaviours(t),
    ],
    if (factors.isNotEmpty) ...[
      '',
      '### ${t.closingConfidenceTitle}',
      ...factors.map(
        (factor) => '- ${factor.kind.toLabel(t)}: ${factor.toValueLabel()}',
      ),
    ],
    if (touch.productionFiles + touch.testFiles > 0) ...[
      '',
      '### ${t.closingTouchedTitle}',
      touch.toCaption(t),
    ],
    if (pullRequest case (number: _, url: final url)) ...['', url],
  ].join('\n');
}

extension ClosingItemPresentation on ClosingItem {
  String toText(AppLocalizations t) => switch (kind) {
    ClosingItemKind.reported => text,
    ClosingItemKind.deliveryAfterNoGo ||
    ClosingItemKind.deliveryAfterBlock => t.closingDelivery,
  };

  String toWhy(AppLocalizations t) => switch (kind) {
    ClosingItemKind.reported => why,
    ClosingItemKind.deliveryAfterNoGo => t.closingDeliveryNoGo,
    ClosingItemKind.deliveryAfterBlock => t.closingDeliveryBlocked,
  };

  String toMarkdown(AppLocalizations t) => [
    '${mark.symbol} ${toText(t)}',
    if (toWhy(t) case final reason when reason.isNotEmpty) '— $reason',
  ].join(' ');
}

extension ClosingMarkPresentation on ClosingMark {
  String get symbol => switch (this) {
    ClosingMark.done => '✓',
    ClosingMark.failed => '✗',
    ClosingMark.pending => '○',
    ClosingMark.skipped => '–',
  };

  /// [accent] es el verde de la tarjeta, o su violeta si el PR ya entró.
  Color colorOn(Color accent) => switch (this) {
    ClosingMark.done => accent,
    ClosingMark.failed => AppColors.errInk,
    ClosingMark.pending => AppColors.brass,
    ClosingMark.skipped => AppColors.inkSoft,
  };
}

extension ClosingBlockerPresentation on ClosingBlocker {
  /// «✗ 2 tests fallan», o la línea del agente.
  String toTitle(AppLocalizations t) => switch (kind) {
    ClosingBlockerKind.reported => '✗ $title',
    ClosingBlockerKind.failedTests => '✗ ${t.closingFailedTests(count)}',
  };

  String toMarkdown(AppLocalizations t) => [
    toTitle(t),
    if (where.isNotEmpty) '· $where',
    if (why.isNotEmpty) '— $why',
    if (todo.isNotEmpty) t.closingTodo(todo),
  ].join(' ');
}

extension ClosingKpiPresentation on ClosingKpi {
  Color colorOn(Color accent) => switch (isGood) {
    true => accent,
    false => AppColors.errInk,
  };

  /// «unit · todos pasan», «fallan de 1627 · test/order», «mutaciones
  /// detectadas».
  String toLabel(AppLocalizations t) => switch (kind) {
    ClosingKpiKind.testsFailing => [
      t.closingKpiFailing(total),
      label,
    ].where((part) => part.isNotEmpty).join(' · '),
    ClosingKpiKind.testsPassing => [
      label,
      t.closingKpiPassing,
    ].where((part) => part.isNotEmpty).join(' · '),
    ClosingKpiKind.mutations => t.closingKpiMutations,
    ClosingKpiKind.metric => label,
  };
}

extension ClosingFactorKindPresentation on ClosingFactorKind {
  String toLabel(AppLocalizations t) => switch (this) {
    ClosingFactorKind.tests => t.closingFactorTests,
    ClosingFactorKind.coverage => t.closingFactorCoverage,
    ClosingFactorKind.audit => t.closingFactorAudit,
    ClosingFactorKind.mutations => t.closingFactorMutations,
    ClosingFactorKind.device => t.closingFactorDevice,
  };
}

extension ClosingFactorPresentation on ClosingFactor {
  /// «100», «6/6», «GO», «NO-GO», «3/3», «—».
  String toValueLabel() => switch ((kind, isTested)) {
    (_, false) => '—',
    (ClosingFactorKind.tests, true) => '${(score * 100).round()}',
    (ClosingFactorKind.audit, true) => score >= 1 ? 'GO' : 'NO-GO',
    (ClosingFactorKind.device, true) => '✓',
    (ClosingFactorKind.coverage || ClosingFactorKind.mutations, true) =>
      '$hit/$total',
  };

  /// [accent] entero (verde, o violeta si el PR ya entró), latón si le falta
  /// poco o no se probó, rojo si no.
  Color colorOn(Color accent) => switch ((isTested, score)) {
    (false, _) => AppColors.brass,
    (true, >= 1) => accent,
    (true, >= 0.65) => AppColors.brass,
    _ => AppColors.removed,
  };

  Color valueColorOn(Color accent) => switch ((isTested, score)) {
    (true, >= 1) => accent,
    (false, _) || (true, >= 0.65) => AppColors.brass,
    _ => AppColors.errInk,
  };
}

extension ClosingTouchPresentation on ClosingTouch {
  /// «1 archivo de producción · 2 de test · +167 −1».
  String toCaption(AppLocalizations t) => [
    if (productionFiles > 0) t.closingTouchProduction(productionFiles),
    if (testFiles > 0) t.closingTouchTests(testFiles),
    '${added.toAddedCount()} ${removed.toRemovedCount()}',
    if (outOfScope.isNotEmpty) t.closingTouchOutOfScope(outOfScope.join(', ')),
  ].join(' · ');
}

extension MergedCleanupStepPresentation on MergedCleanupStep {
  String get symbol => switch (result) {
    WorktreeStepResult.ok => '✓',
    WorktreeStepResult.skipped => '–',
    WorktreeStepResult.failed => '✗',
  };

  Color colorOn(Color accent) => switch (result) {
    WorktreeStepResult.ok => accent,
    WorktreeStepResult.skipped => AppColors.brass,
    WorktreeStepResult.failed => AppColors.errInk,
  };

  /// «Remove the worktree», «Pull main in the main tree».
  String toLabel(AppLocalizations t) => switch (kind) {
    MergedCleanupStepKind.removeWorktree => t.closingCleanupRemoveWorktree,
    MergedCleanupStepKind.pullMain => t.closingCleanupPullMain,
    MergedCleanupStepKind.deleteBranch => t.closingCleanupDeleteBranch,
  };

  /// Why it was skipped or failed, empty when it ran.
  String toReason(AppLocalizations t) => switch (reason) {
    MergedCleanupReason.none => '',
    MergedCleanupReason.noWorktree => t.closingCleanupNoWorktree,
    MergedCleanupReason.activeWorktree => t.closingCleanupActiveWorktree,
    MergedCleanupReason.uncommittedChanges => t.closingCleanupUncommitted,
    MergedCleanupReason.unpushedCommits => t.closingCleanupUnpushed,
    MergedCleanupReason.branchInUse => t.closingCleanupBranchInUse,
    MergedCleanupReason.noBranch => t.closingCleanupNoBranch,
    MergedCleanupReason.notMerged => t.closingCleanupNotMerged,
    MergedCleanupReason.notOnBase => t.closingCleanupNotOnBase,
    MergedCleanupReason.mainDirty => t.closingCleanupMainDirty,
    MergedCleanupReason.noRemote => t.closingCleanupNoRemote,
    MergedCleanupReason.gitError => t.closingCleanupGitError,
  };

  /// «has uncommitted changes · /work/keel-ui-pr-merged».
  String toNote(AppLocalizations t) =>
      [toReason(t), detail].where((part) => part.isNotEmpty).join(' · ');
}

extension ClosingChipPresentation on ClosingChip {
  /// «⚡ code-review», «Bash 18», «base de saber: nui-docs».
  String toLabel(AppLocalizations t) => switch (kind) {
    ClosingChipKind.skill => '⚡ $label',
    ClosingChipKind.subagents => t.closingSubagents(count),
    ClosingChipKind.knowledge => t.closingKnowledgeBase(label),
    ClosingChipKind.ticket => '$detail $label',
    ClosingChipKind.tool ||
    ClosingChipKind.mcpTool ||
    ClosingChipKind.keelTool => '$label $count',
    ClosingChipKind.agent ||
    ClosingChipKind.rule ||
    ClosingChipKind.document => label,
  };

  /// Lo que va apagado al lado: «GO», «38 min», «MCP», «Explore».
  String toDetail(AppLocalizations t) => switch (kind) {
    ClosingChipKind.agent when durationMs > 0 => durationMs.toDurationLabel(t),
    ClosingChipKind.agent || ClosingChipKind.subagents => detail,
    ClosingChipKind.mcpTool => t.closingToolMcp,
    ClosingChipKind.keelTool => t.closingToolKeel,
    ClosingChipKind.skill ||
    ClosingChipKind.rule ||
    ClosingChipKind.document ||
    ClosingChipKind.knowledge ||
    ClosingChipKind.ticket ||
    ClosingChipKind.tool => '',
  };
}
