import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keel_core/modules/projects/model/migration_coverage.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/diff_line.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/file_diff.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';

/// Los tonos de los reportes del hilo. Todos salen de [AppColors] y de la
/// paleta de miembros: el fondo verde de una línea sumada es el `added` muy
/// diluido, no un verde nuevo. Así el reporte vive en el mismo mundo de color
/// que el resto de la app.
abstract final class ThreadTones {
  static final addedWash = AppColors.added.withValues(alpha: 0.14);
  static final removedWash = AppColors.removed.withValues(alpha: 0.14);
  static final removedInk = AppColors.errInk.withValues(alpha: 0.72);
  static final addedFill = AppColors.added.withValues(alpha: 0.2);
  static final removedFill = AppColors.removed.withValues(alpha: 0.22);
  static final addedEdge = AppColors.added.withValues(alpha: 0.45);
  static final removedEdge = AppColors.removed.withValues(alpha: 0.45);
  static final brassEdge = AppColors.brass.withValues(alpha: 0.3);
  static final brassFill = AppColors.brass.withValues(alpha: 0.18);
  static final neutralEdge = AppColors.inkFaint.withValues(alpha: 0.35);
  static final graphEdge = AppColors.inkFaint.withValues(alpha: 0.6);
  static final serviceInk = kProjectMemberPalette.first;
  static final serviceFill = kProjectMemberPalette.first.withValues(
    alpha: 0.16,
  );
}

/// Cómo se pinta cada línea del archivo abierto.
extension DiffLineKindPresentation on DiffLineKind {
  Color get background => switch (this) {
    DiffLineKind.same => Colors.transparent,
    DiffLineKind.added => ThreadTones.addedWash,
    DiffLineKind.removed => ThreadTones.removedWash,
  };

  Color get gutterInk => switch (this) {
    DiffLineKind.same => AppColors.inkFaint,
    DiffLineKind.added => AppColors.added,
    DiffLineKind.removed => ThreadTones.removedInk,
  };

  Color get codeInk => switch (this) {
    DiffLineKind.same || DiffLineKind.added => AppColors.ink,
    DiffLineKind.removed => ThreadTones.removedInk,
  };

  TextDecoration get decoration => switch (this) {
    DiffLineKind.same || DiffLineKind.added => TextDecoration.none,
    DiffLineKind.removed => TextDecoration.lineThrough,
  };

  Color get markColor => switch (this) {
    DiffLineKind.same => Colors.transparent,
    DiffLineKind.added => AppColors.added,
    DiffLineKind.removed => AppColors.removed,
  };
}

/// Una línea tal como se dibuja: el tabulador a cuatro espacios, que es lo
/// que mide [FileDiff.longestLineLength].
extension DiffLineDisplay on DiffLine {
  String get displayText => text.replaceAll('\t', '    ');
}

/// Las medidas del código: la letra es monoespaciada, así que el ancho de una
/// línea es su largo por el avance de un carácter (600/1000 em en JetBrains
/// Mono).
extension FileDiffMetrics on FileDiff {
  static const fontSize = 11.5;
  static const rowHeight = 18.0;
  static const maxHeight = 250.0;
  static const _charWidth = fontSize * 0.6;
  static const _gutterPadding = 10.0;
  static const _codePadding = 12.0;

  /// Un carácter de holgura: al ancho justo, el redondeo del texto parte el
  /// número en dos líneas y se ve cortado.
  double get gutterWidth =>
      (numberDigits + 1) * _charWidth + _gutterPadding * 2;

  double get codeWidth => longestLineLength * _charWidth + _codePadding * 2;

  /// El ancho del código sin cortar, o el disponible si el archivo es
  /// angosto: el fondo de una línea cambiada llega siempre hasta el borde.
  double contentWidth(double available) =>
      math.max(available, gutterWidth + codeWidth);

  double viewHeight(int rowCount) =>
      (rowCount * rowHeight).clamp(rowHeight, maxHeight);

  /// Dónde termina el texto de [line], desde el borde izquierdo de la fila:
  /// ahí aparece la acción «preguntar» al pasar el mouse.
  double lineEndOf(DiffLine line) =>
      gutterWidth + _codePadding + line.displayText.length * _charWidth;
}

/// Los contadores de un cambio: «+49» y «−1».
extension ThreadLineCount on int {
  String toAddedCount() => '+$this';

  String toRemovedCount() => '−$this';

  /// Una duración en milisegundos: «42 s», «38 min», «1 h 12 min».
  String toDurationLabel(AppLocalizations t) {
    final duration = Duration(milliseconds: this);
    if (duration.inMinutes < 1) {
      return t.threadDurationSeconds(duration.inSeconds);
    }
    if (duration.inHours < 1) return t.durationMinutesShort(duration.inMinutes);
    final minutes = duration.inMinutes.remainder(60);
    if (minutes == 0) return t.durationHoursShort(duration.inHours);
    return t.threadDurationHoursMinutes(duration.inHours, minutes);
  }

  /// Tokens redondeados como se leen de un vistazo: «820 tok», «31 k tok»,
  /// «1.2 M tok».
  String toTokenLabel(AppLocalizations t) {
    if (this < 1000) return t.threadTokensCount(this);
    if (this < 1000000) return t.threadTokensThousands((this / 1000).round());
    return t.threadTokensMillions((this / 1000000).toStringAsFixed(1));
  }
}

extension MigrationCoverageAreaLabel on MigrationCoverageArea {
  String toLabel(AppLocalizations t) => switch (this) {
    MigrationCoverageArea.model => t.threadCoverageAreaModel,
    MigrationCoverageArea.serialization => t.threadCoverageAreaSerialization,
    MigrationCoverageArea.persistence => t.threadCoverageAreaPersistence,
    MigrationCoverageArea.dataMigration => t.threadCoverageAreaDataMigration,
    MigrationCoverageArea.callers => t.threadCoverageAreaCallers,
    MigrationCoverageArea.compatibility => t.threadCoverageAreaCompatibility,
    MigrationCoverageArea.tests => t.threadCoverageAreaTests,
    MigrationCoverageArea.ui => t.threadCoverageAreaUi,
  };
}

extension MigrationCoverageStatusPresentation on MigrationCoverageStatus {
  String toLabel(AppLocalizations t) => switch (this) {
    MigrationCoverageStatus.satisfied => t.threadCoverageStatusSatisfied,
    MigrationCoverageStatus.pending => t.threadCoverageStatusPending,
    MigrationCoverageStatus.notApplicable =>
      t.threadCoverageStatusNotApplicable,
  };

  Color get ink => switch (this) {
    MigrationCoverageStatus.satisfied => AppColors.added,
    MigrationCoverageStatus.pending => AppColors.brass,
    MigrationCoverageStatus.notApplicable => AppColors.inkFaint,
  };

  Color get border => switch (this) {
    MigrationCoverageStatus.satisfied => ThreadTones.addedEdge,
    MigrationCoverageStatus.pending => ThreadTones.brassEdge,
    MigrationCoverageStatus.notApplicable => AppColors.rule,
  };
}

/// El encabezado de la matriz y su reparto en filas de la grilla.
extension MigrationCoverageSummary on List<MigrationCoverageItem> {
  static const columns = 4;

  /// «6 de 8 áreas resueltas · 2 no aplican».
  String toSummary(AppLocalizations t) {
    final resolved = where(
      (item) => item.status == MigrationCoverageStatus.satisfied,
    ).length;
    final notApplicable = where(
      (item) => item.status == MigrationCoverageStatus.notApplicable,
    ).length;
    return [
      t.threadCoverageResolved(resolved, length),
      if (notApplicable > 0) t.threadCoverageNotApplicable(notApplicable),
    ].join(' · ');
  }

  /// Las celdas de a [columns] por fila; la última se completa con huecos
  /// para que sus celdas midan lo mismo que las de arriba.
  List<List<MigrationCoverageItem?>> toGridRows() => [
    for (var start = 0; start < length; start += columns)
      List.generate(
        columns,
        (offset) => start + offset < length ? this[start + offset] : null,
      ),
  ];
}

extension AgentUsageRowPresentation on AgentUsageRow {
  String toNameLabel(AppLocalizations t) =>
      isSubagents ? t.threadUsageSubagents(label) : label;

  /// «48 % · 38 min» para un agente; los tokens para los subagentes, que
  /// corren en paralelo y su tiempo no se suma al de la sesión.
  String toValueLabel(AppLocalizations t) => isSubagents
      ? tokens.toTokenLabel(t)
      : t.threadUsageShareTime(
          (barFraction * 100).round(),
          durationMs.toDurationLabel(t),
        );

  double get barFraction => share.clamp(0.0, 1.0);

  Color get barColor =>
      isSubagents ? AppColors.inkFaint : memberColorFor(paletteIndex);

  Color get nameInk => isSubagents ? AppColors.inkFaint : AppColors.ink;
}

extension VerdictCheckPresentation on VerdictCheck {
  String toLabel(AppLocalizations t) => switch (state) {
    VerdictCheckState.ok => t.threadVerdictCheckOk(label),
    VerdictCheckState.failed => t.threadVerdictCheckFailed(label),
    VerdictCheckState.pending => t.threadVerdictCheckPending(label),
  };

  Color get ink => switch (state) {
    VerdictCheckState.ok => AppColors.added,
    VerdictCheckState.failed => AppColors.errInk,
    VerdictCheckState.pending => AppColors.inkSoft,
  };

  Color get border => switch (state) {
    VerdictCheckState.ok => ThreadTones.addedEdge,
    VerdictCheckState.failed => ThreadTones.removedEdge,
    VerdictCheckState.pending => AppColors.rule,
  };
}

extension StepVerdictPresentation on StepVerdict {
  String toBigLabel(AppLocalizations t) =>
      go ? t.chatOutcomeGo : t.chatOutcomeNoGo;

  /// « · con-app-preaudit · 11:37», detrás del título en negrita.
  String toByline(AppLocalizations t, String locale) =>
      t.threadVerdictByline(authorName, DateFormat.Hm(locale).format(at));

  Color get accent => go ? AppColors.added : AppColors.removed;

  Color get bigInk => go ? AppColors.added : AppColors.errInk;

  Color get border => go ? ThreadTones.addedEdge : ThreadTones.removedEdge;

  /// La franja: el color del veredicto que se apaga hacia la derecha.
  LinearGradient get wash => LinearGradient(
    colors: [accent.withValues(alpha: 0.16), accent.withValues(alpha: 0.04)],
  );
}

extension ImpactNodePresentation on ImpactNode {
  bool get isTest =>
      kind == ImpactNodeKind.testPass || kind == ImpactNodeKind.testFail;

  Color get fill => switch (kind) {
    ImpactNodeKind.changed || ImpactNodeKind.testPass => ThreadTones.addedFill,
    ImpactNodeKind.uses => AppColors.panel,
    ImpactNodeKind.moreUses => AppColors.bg,
    ImpactNodeKind.testFail => ThreadTones.removedFill,
  };

  Color get stroke => switch (kind) {
    ImpactNodeKind.changed => AppColors.added,
    ImpactNodeKind.uses || ImpactNodeKind.moreUses => ThreadTones.neutralEdge,
    ImpactNodeKind.testPass => ThreadTones.addedEdge,
    ImpactNodeKind.testFail => AppColors.removed,
  };

  Color get labelInk => switch (kind) {
    ImpactNodeKind.changed || ImpactNodeKind.uses => AppColors.ink,
    ImpactNodeKind.moreUses => AppColors.inkSoft,
    ImpactNodeKind.testPass => AppColors.added,
    ImpactNodeKind.testFail => AppColors.errInk,
  };

  Color get detailInk => switch (kind) {
    ImpactNodeKind.changed || ImpactNodeKind.testPass => AppColors.added,
    ImpactNodeKind.uses || ImpactNodeKind.moreUses => AppColors.inkSoft,
    ImpactNodeKind.testFail => AppColors.errInk,
  };

  /// El nombre del nodo: el archivo, o «+5 archivos más».
  String toLabel(AppLocalizations t) => switch (kind) {
    ImpactNodeKind.moreUses => t.threadImpactMoreFiles(hiddenCount),
    ImpactNodeKind.changed ||
    ImpactNodeKind.uses ||
    ImpactNodeKind.testPass ||
    ImpactNodeKind.testFail => label,
  };

  /// La segunda línea de un archivo: «cambiado · +49 −1» o «lo lee · sin
  /// cambios».
  String toDetailLine(AppLocalizations t) => switch (kind) {
    ImpactNodeKind.changed =>
      detail.isEmpty
          ? t.threadImpactChangedPlain
          : t.threadImpactChanged(detail),
    ImpactNodeKind.uses => detail.isEmpty ? t.threadImpactUsesReads : detail,
    ImpactNodeKind.moreUses ||
    ImpactNodeKind.testPass ||
    ImpactNodeKind.testFail => detail,
  };

  /// La única línea de un test: «order_form.test · 1627».
  String toTestLine(AppLocalizations t) =>
      detail.isEmpty ? label : t.threadImpactTestDetail(label, detail);

  IconData get testIcon =>
      kind == ImpactNodeKind.testFail ? Icons.close : Icons.check;
}
