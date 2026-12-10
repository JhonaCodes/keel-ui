import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_view.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_crew_entry.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';

extension ThreadStepStatusPresentation on ThreadStepStatus {
  /// El relleno del punto del riel; un paso pendiente es solo un aro.
  Color get dotFill => switch (this) {
    ThreadStepStatus.done => AppColors.added,
    ThreadStepStatus.running => AppColors.brass,
    ThreadStepStatus.failed => AppColors.removed,
    ThreadStepStatus.pending => Colors.transparent,
  };

  BorderSide get dotRing => switch (this) {
    ThreadStepStatus.pending => const BorderSide(
      color: AppColors.inkFaint,
      width: 1.5,
    ),
    ThreadStepStatus.done ||
    ThreadStepStatus.running ||
    ThreadStepStatus.failed => BorderSide.none,
  };

  /// El halo del paso que corre.
  List<BoxShadow> get dotHalo => switch (this) {
    ThreadStepStatus.running => [
      BoxShadow(color: TimelineTones.runningHalo, spreadRadius: 3),
    ],
    ThreadStepStatus.done ||
    ThreadStepStatus.pending ||
    ThreadStepStatus.failed => const [],
  };

  Color get metaInk => switch (this) {
    ThreadStepStatus.running => AppColors.brass,
    ThreadStepStatus.failed => AppColors.errInk,
    ThreadStepStatus.done || ThreadStepStatus.pending => AppColors.inkFaint,
  };

  Color get titleInk => switch (this) {
    ThreadStepStatus.pending => AppColors.inkSoft,
    ThreadStepStatus.done ||
    ThreadStepStatus.running ||
    ThreadStepStatus.failed => AppColors.ink,
  };
}

extension ThreadStepPresentation on ThreadStep {
  /// «✓ 6 min», «● en curso · 4 min», «pendiente», «✗ falló · 2 min».
  String toStatusLabel(AppLocalizations t) => switch (status) {
    ThreadStepStatus.done => t.threadStepDone(durationMs.toDurationLabel(t)),
    ThreadStepStatus.running => t.threadStepRunning(
      durationMs.toDurationLabel(t),
    ),
    ThreadStepStatus.pending => t.threadStepPending,
    ThreadStepStatus.failed => t.threadStepFailed(
      durationMs.toDurationLabel(t),
    ),
  };

  /// «planner · 9 herramientas · 1 subagente».
  /// Lo que sigue al nombre del dueño: « · 12 herramientas · 2 subagentes».
  String toOwnerExtras(AppLocalizations t) => [
    if (toolRows.isNotEmpty) t.threadToolCount(toolRows.length),
    if (subagents.isNotEmpty) t.threadSubagentCount(subagents.length),
  ].map((part) => ' · $part').join();

  String toOwnerLine(AppLocalizations t) => [
    ?owner?.name,
    if (toolRows.isNotEmpty) t.threadToolCount(toolRows.length),
    if (subagents.isNotEmpty) t.threadSubagentCount(subagents.length),
  ].join(' · ');
}

extension ThreadCrewEntryPresentation on ThreadCrewEntry {
  /// «dueño», el puesto, o nada.
  String toTag(AppLocalizations t) => switch ((isOwner, hasRoleTag)) {
    (true, _) => t.threadCrewOwner,
    (false, true) => badge.role,
    (false, false) => '',
  };
}

extension SessionThreadTabPresentation on SessionThreadTab {
  /// «Hilo», «Cambios · 3», «Herramientas · 41».
  String toLabel(AppLocalizations t, SessionTimelineView? view) => switch ((
    this,
    view,
  )) {
    (SessionThreadTab.thread, _) => t.threadTabThread,
    (SessionThreadTab.changes, final SessionTimelineView view)
        when view.timeline.fileChanges.isNotEmpty =>
      t.threadTabCount(t.threadTabChanges, view.timeline.fileChanges.length),
    (SessionThreadTab.changes, _) => t.threadTabChanges,
    (SessionThreadTab.tools, final SessionTimelineView view)
        when view.timeline.toolCallCount > 0 =>
      t.threadTabCount(t.threadTabTools, view.timeline.toolCallCount),
    (SessionThreadTab.tools, _) => t.threadTabTools,
    (SessionThreadTab.usage, _) => t.threadTabUsage,
    (SessionThreadTab.map, _) => t.labelMap,
    (SessionThreadTab.e2e, _) => t.labelE2e,
  };
}

extension SessionTimelineViewPresentation on SessionTimelineView {
  /// «workflow ticket-linear-a-pr · paso 3 de 5 · 1 h 12 min».
  String toMetaLine(AppLocalizations t) => [
    if (workflowName.isNotEmpty) t.threadHeaderWorkflow(workflowName),
    if (stepCount > 0) t.threadHeaderStep(stepNumber, stepCount),
    if (durationMs > 0) durationMs.toDurationLabel(t),
  ].join(' · ');
}
