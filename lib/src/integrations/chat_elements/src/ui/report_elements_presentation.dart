import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keel_core/modules/agents/model/test_run/test_case.dart';
import 'package:keel_core/modules/agents/model/test_run/test_case_status.dart';
import 'package:keel_core/modules/agents/model/test_run/test_run.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_file_group.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_filter.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_view.dart';
import 'package:keel_ui/src/modules/agents/model/counterfactual_entry.dart';
import 'package:keel_ui/src/modules/agents/model/verification_check.dart';
import 'package:keel_ui/src/modules/agents/model/verification_status.dart';

/// Cómo se ve cada estado de un chequeo: ✓ verde, ✗ rojo, ○ latón y – gris.
extension VerificationStatusPresentation on VerificationStatus {
  IconData get icon => switch (this) {
    VerificationStatus.ok => Icons.check,
    VerificationStatus.failed => Icons.close,
    VerificationStatus.pending => Icons.radio_button_unchecked,
    VerificationStatus.notDone => Icons.remove,
  };

  Color get color => switch (this) {
    VerificationStatus.ok => AppColors.added,
    VerificationStatus.failed => AppColors.errInk,
    VerificationStatus.pending => AppColors.brass,
    VerificationStatus.notDone => AppColors.inkSoft,
  };

  /// El borde de la pastilla: el color del estado, apagado.
  Color get pillBorder => switch (this) {
    VerificationStatus.ok => AppColors.added.withValues(alpha: 0.45),
    VerificationStatus.failed => AppColors.removed.withValues(alpha: 0.5),
    VerificationStatus.pending => AppColors.brass.withValues(alpha: 0.3),
    VerificationStatus.notDone => AppColors.rule,
  };

  Color get pillText => switch (this) {
    VerificationStatus.notDone => AppColors.ink,
    _ => color,
  };

  String toPillLabel(AppLocalizations t) => switch (this) {
    VerificationStatus.ok => t.verificationPillOk,
    VerificationStatus.failed => t.verificationPillFailed,
    VerificationStatus.pending => t.verificationPillPending,
    VerificationStatus.notDone => t.verificationPillNotDone,
  };
}

extension VerificationCheckPresentation on VerificationCheck {
  /// Lo que dice la pastilla: lo que eligió el agente, o el estado.
  String toPillLabel(AppLocalizations t) =>
      pill.isEmpty ? status.toPillLabel(t) : pill;
}

/// El resumen del encabezado: «4 hechas · 1 falló · 1 sin hacer». Solo los
/// estados que tienen algún chequeo.
extension VerificationSummaryPresentation on List<VerificationCheck> {
  String toSummary(AppLocalizations t) => [
    for (final status in VerificationStatus.values)
      if (countOf(status) case final count when count > 0)
        switch (status) {
          VerificationStatus.ok => t.verificationSummaryOk(count),
          VerificationStatus.failed => t.verificationSummaryFailed(count),
          VerificationStatus.pending => t.verificationSummaryPending(count),
          VerificationStatus.notDone => t.verificationSummaryNotDone(count),
        },
  ].join(' · ');
}

/// El resumen de los contrafactuales: «4 cambios · todos restaurados».
extension CounterfactualSummaryPresentation on List<CounterfactualEntry> {
  String toSummary(AppLocalizations t) => [
    t.counterfactualsCount(length),
    if (allRestored) t.counterfactualsAllRestored,
    if (notRestoredCount > 0) t.counterfactualsNotRestored(notRestoredCount),
  ].join(' · ');
}

/// Una métrica de verificación partida en su número y su etiqueta: «1627»
/// en negrita y «unit» al lado. Sin número adelante, todo es etiqueta.
extension VerificationMetricParts on String {
  static final _leadingValue = RegExp(r'^([\d.,/%]+)\s*(.*)$');

  ({String value, String label}) toMetricParts() =>
      switch (_leadingValue.firstMatch(trim())) {
        final RegExpMatch match => (
          value: match.group(1) ?? '',
          label: match.group(2) ?? '',
        ),
        null => (value: '', label: trim()),
      };

  /// Un texto con un número adentro partido alrededor de él, para resaltar
  /// solo el número: «552 pasan» → («», «552», « pasan»).
  ({String before, String number, String after}) splitAroundCount(int count) {
    final number = '$count';
    final index = indexOf(number);
    if (index < 0) return (before: this, number: '', after: '');
    return (
      before: substring(0, index),
      number: number,
      after: substring(index + number.length),
    );
  }
}

/// Cómo se ve un test según cómo está.
extension TestCaseStatusPresentation on TestCaseStatus {
  Color get color => switch (this) {
    TestCaseStatus.passed => AppColors.added,
    TestCaseStatus.failed => AppColors.errInk,
    TestCaseStatus.running => AppColors.brass,
    TestCaseStatus.skipped => AppColors.inkFaint,
  };

  IconData get icon => switch (this) {
    TestCaseStatus.passed => Icons.check,
    TestCaseStatus.failed => Icons.close,
    TestCaseStatus.running => Icons.more_horiz,
    TestCaseStatus.skipped => Icons.remove,
  };

  /// La línea de 1 px bajo el test: indeterminada mientras corre, llena al
  /// terminar.
  double? get progressValue => switch (this) {
    TestCaseStatus.running => null,
    _ => 1,
  };

  /// El color de esa línea: latón mientras corre; al terminar, el del
  /// estado bien apagado, para que la lista no se vuelva ruidosa.
  Color get progressColor => switch (this) {
    TestCaseStatus.running => AppColors.brass,
    TestCaseStatus.passed => AppColors.added.withValues(alpha: 0.3),
    TestCaseStatus.failed => AppColors.removed.withValues(alpha: 0.45),
    TestCaseStatus.skipped => AppColors.inkFaint.withValues(alpha: 0.25),
  };
}

/// Una duración de test: «42 ms», «1,2 s».
extension TestDurationLabel on int {
  static const _secondsPattern = '0.0';

  String toTestDuration(AppLocalizations t) => this < 1000
      ? t.testRunDurationMs(this)
      : t.testRunDurationSeconds(
          NumberFormat(_secondsPattern, t.localeName).format(this / 1000),
        );
}

extension TestRunFilterPresentation on TestRunFilter {
  String toLabel(AppLocalizations t, TestRun run) => switch (this) {
    TestRunFilter.all => t.testRunFilterAll,
    TestRunFilter.failed => t.testRunFilterFailed(run.countFor(this)),
    TestRunFilter.passed => t.testRunFilterPassed(run.countFor(this)),
  };
}

/// El reloj de una corrida: «0:42», «1:58», «1:02:05».
extension RunClockLabel on int {
  String toRunClock() {
    final duration = Duration(milliseconds: this < 0 ? 0 : this);
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours == 0) return '${duration.inMinutes}:$seconds';
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    return '${duration.inHours}:$minutes:$seconds';
  }
}

extension TestRunPresentation on TestRun {
  /// Lo que dice la fila del `Bash` que la lanzó, con su reloj [clock].
  String toRowOutcome(AppLocalizations t, String clock) => switch (this) {
    TestRun(isRunning: true) => t.testRunRowRunning(clock),
    TestRun(failedCount: > 0) => t.testRunRowFailed(failedCount, clock),
    _ => t.testRunRowPassed(passedCount, clock),
  };

  Color get rowOutcomeInk => switch (this) {
    TestRun(isRunning: true) => AppColors.brass,
    TestRun(failedCount: > 0) => AppColors.errInk,
    _ => AppColors.added,
  };

  /// Lo que acompaña al número grande de una corrida terminada con fallas:
  /// «1625 pasan · 2 omitidos».
  String toFinishedSubtitle(AppLocalizations t) => [
    t.testRunPassedCount(passedCount),
    if (skippedCount > 0) t.testRunSkippedCount(skippedCount),
  ].join(' · ');
}

extension TestCasePresentation on TestCase {
  /// «42 ms», «1,2 s», «corriendo» mientras corre; vacío si no se midió.
  String toDurationLabel(AppLocalizations t) => switch (this) {
    TestCase(isFinished: false) => t.testRunTestRunning,
    TestCase(durationMs: final int ms) => ms.toTestDuration(t),
    _ => '',
  };

  Color get durationColor => isFinished ? AppColors.inkFaint : AppColors.brass;
}

extension TestFileGroupPresentation on TestFileGroup {
  /// Al lado del nombre: «1 falla» en rojo, «9 / 9 ✓» en verde, o nada.
  String toStatusLabel(AppLocalizations t) => switch (this) {
    TestFileGroup(hasFailures: true) => t.testRunFailedCount(failedCount),
    TestFileGroup(isAllPassed: true) =>
      '${t.testRunFileProgress(passedCount, totalCount)} ✓',
    _ => '',
  };

  Color get statusColor => hasFailures ? AppColors.errInk : AppColors.added;

  /// A la derecha: cuánto tardó si todo pasó, o cuántos van «38 / 40».
  String toTrailingLabel(AppLocalizations t) => switch (this) {
    TestFileGroup(isAllPassed: true, durationMs: final int ms) =>
      ms.toTestDuration(t),
    _ => t.testRunFileProgress(passedCount, totalCount),
  };

  /// El nombre del archivo sin la carpeta: la ruta entera no entra a 320 px.
  /// Si la salida no dijo el archivo, lo que nombra el comando.
  String toFileLabel(TestRun run) => switch (file.split('/').last) {
    '' => run.targetLabel,
    final name => name,
  };
}
