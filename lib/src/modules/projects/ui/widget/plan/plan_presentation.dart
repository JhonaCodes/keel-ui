import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_status.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_view.dart';
import 'package:keel_ui/src/modules/projects/model/plan/session_plan_view.dart';

/// Las medidas de la lista del plan y de su detalle, del diseño.
abstract final class PlanMetrics {
  static const groupIndent = 24.0;
  static const taskIndent = 38.0;
  static const trailingInset = 8.0;
  static const rowSize = 12.0;
  static const smallSize = 11.0;
  static const tinySize = 10.5;
  static const glyphWidth = 14.0;
  static const badgeSize = 16.0;
  static const durationWidth = 46.0;
  static const barHeight = 3.0;
  static const groupBarWidth = 34.0;
  static const selectedEdge = 2.0;
  static const pulse = 8.0;
  static const detailWidth = 560.0;
  static const detailLabelWidth = 110.0;
}

/// Los signos de la lista: ✓ hecha · ▶ en curso · ○ pendiente · ✗ falló.
abstract final class PlanGlyphs {
  static const done = '✓';
  static const running = '▶';
  static const pending = '○';
  static const failed = '✗';
  static const discarded = '–';
  static const open = '▾';
  static const closed = '▸';
  static const separator = ' · ';
  static const chain = ' → ';
}

/// Los tonos de la lista del plan, todos de [AppColors].
abstract final class PlanTones {
  static final pulseHalo = AppColors.brass.withValues(alpha: 0.2);
  static final runningEdge = AppColors.brass.withValues(alpha: 0.35);
  static final doneEdge = AppColors.added.withValues(alpha: 0.45);
  static final failedEdge = AppColors.removed.withValues(alpha: 0.45);
}

extension PlanTaskStatusPresentation on PlanTaskStatus {
  String get glyph => switch (this) {
    PlanTaskStatus.done => PlanGlyphs.done,
    PlanTaskStatus.running => PlanGlyphs.running,
    PlanTaskStatus.pending => PlanGlyphs.pending,
    PlanTaskStatus.failed => PlanGlyphs.failed,
    PlanTaskStatus.discarded => PlanGlyphs.discarded,
  };

  Color get ink => switch (this) {
    PlanTaskStatus.done => AppColors.added,
    PlanTaskStatus.running => AppColors.brass,
    PlanTaskStatus.failed => AppColors.errInk,
    PlanTaskStatus.pending || PlanTaskStatus.discarded => AppColors.inkFaint,
  };

  /// El nombre de la tarea: apagado si ya salió de la lista de lo que falta.
  Color get titleInk => switch (this) {
    PlanTaskStatus.done || PlanTaskStatus.discarded => AppColors.inkSoft,
    PlanTaskStatus.running ||
    PlanTaskStatus.pending ||
    PlanTaskStatus.failed => AppColors.ink,
  };

  /// La duración: dorada la que sigue corriendo.
  Color get durationInk => switch (this) {
    PlanTaskStatus.running => AppColors.brass,
    PlanTaskStatus.done ||
    PlanTaskStatus.pending ||
    PlanTaskStatus.failed ||
    PlanTaskStatus.discarded => AppColors.inkFaint,
  };

  Color get pillEdge => switch (this) {
    PlanTaskStatus.running => PlanTones.runningEdge,
    PlanTaskStatus.done => PlanTones.doneEdge,
    PlanTaskStatus.failed => PlanTones.failedEdge,
    PlanTaskStatus.pending || PlanTaskStatus.discarded => AppColors.rule,
  };

  TextDecoration get decoration => switch (this) {
    PlanTaskStatus.discarded => TextDecoration.lineThrough,
    PlanTaskStatus.done ||
    PlanTaskStatus.running ||
    PlanTaskStatus.pending ||
    PlanTaskStatus.failed => TextDecoration.none,
  };

  String toLabel(AppLocalizations t) => switch (this) {
    PlanTaskStatus.done => t.planStatusDone,
    PlanTaskStatus.running => t.planStatusRunning,
    PlanTaskStatus.pending => t.planStatusPending,
    PlanTaskStatus.failed => t.planStatusFailed,
    PlanTaskStatus.discarded => t.planStatusDiscarded,
  };
}

extension PlanTaskViewPresentation on PlanTaskView {
  /// «38 min», o vacío si no corrió.
  String toDurationLabel(AppLocalizations t) =>
      durationMs > 0 ? durationMs.toDurationLabel(t) : '';

  /// «· v2» desde la segunda corrida de su paso; vacío antes.
  String toVersionLabel(AppLocalizations t) =>
      version > 1 ? t.planTaskVersion(version) : '';

  /// «Planificar CON-2798»: el verbo con su ticket.
  String get detailTitle => hasTicket ? '$title $ticketKey' : title;

  /// La pastilla del detalle: «en curso · 2 min».
  String toPillLabel(AppLocalizations t) => [
    status.toLabel(t),
    if (toDurationLabel(t) case final duration when duration.isNotEmpty)
      duration,
  ].join(PlanGlyphs.separator);

  /// «12:29 · hace 2 min».
  String toStartedLabel(AppLocalizations t, String locale) =>
      switch (startedAt) {
        final DateTime at => [
          DateFormat.Hm(locale).format(at),
          at.toElapsed(t),
        ].join(PlanGlyphs.separator),
        null => '',
      };

  /// La hora de lo último que dijo: «12:31».
  String toLastSaidClock(String locale) => switch (lastSaidAt) {
    final DateTime at => DateFormat.Hm(locale).format(at),
    null => '',
  };

  /// «2 de 4 · Planificar → Implementar → Auditar → Entregar».
  String toStepLabel(AppLocalizations t, SessionPlanView plan) => [
    t.planDetailStepOf(stepNumber, plan.chain.length),
    if (plan.chain.isNotEmpty) plan.chain.join(PlanGlyphs.chain),
  ].join(PlanGlyphs.separator);

  /// «abrir en Linear ↗» o «abrir en GitHub ↗».
  String toTicketLinkLabel(AppLocalizations t) =>
      isGithubTicket ? t.planTicketOpenGithub : t.planTicketOpenLinear;

  int get toolCallCount =>
      toolTotals.fold(0, (sum, total) => sum + total.count);
}

extension SessionPlanViewPresentation on SessionPlanView {
  /// «plan completo», o «plan cerrado · 2 descartados».
  String toClosingLabel(AppLocalizations t) =>
      discarded == 0 ? t.planClosedComplete : t.planClosedDiscarded(discarded);

  Color get closingInk => discarded == 0 ? AppColors.added : AppColors.inkFaint;
}
