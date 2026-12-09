import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keel_core/integrations/plan_usage/plan_usage.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_labels.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_line.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';

/// Los signos del bloque «Uso de planes». No son palabras: no se traducen.
abstract final class PlanUsageGlyphs {
  static const separator = ' · ';
  static const unknown = '—';
}

/// La marca de cada proveedor en el bloque: su letra y su color, los del
/// mockup (Claude ámbar cálido, Codex tinta, OpenRouter azul acero).
extension PlanProviderMark on PlanProvider {
  String toLogoLetter() => switch (this) {
    .claude => 'C',
    .codex => 'X',
    .openRouter => 'O',
  };

  Color toLogoColor(ColorScheme scheme) => switch (this) {
    .claude => memberColorFor(5),
    .codex => scheme.onSurface,
    .openRouter => memberColorFor(6),
  };
}

/// «Session», «Week», «Credits»… de cada medidor.
extension PlanMeterKindLabel on PlanMeterKind {
  String toLabel(AppLocalizations t) => switch (this) {
    .session => t.usageSession,
    .weekly => t.usageWeek,
    .credits => t.usageCredits,
    .keyLimit => t.usageKeyLimit,
  };
}

/// Los colores de un nivel ya decidido.
extension PlanUsageLevelColor on PlanUsageLevel {
  /// La barra: verde con holgura, dorado alto, rojo crítico.
  Color toBarColor(ColorScheme scheme) =>
      PlanUsageLabels.levelColor(this, scheme);

  /// El número de la cuenta desplegada: tinta, y el rojo legible sobre fondo
  /// oscuro cuando es crítico.
  Color toValueColor(ColorScheme scheme) => switch (this) {
    .normal || .high => scheme.onSurface,
    .critical => scheme.onErrorContainer,
  };

  /// Los números de una línea plegada.
  Color toFoldedColor(ColorScheme scheme) => switch (this) {
    .normal => scheme.onSurfaceVariant,
    .high => scheme.primary,
    .critical => scheme.onErrorContainer,
  };
}

/// Un porcentaje como lo escribe el bloque: «37%», o «—» si no se sabe.
extension PlanUsagePercent on double? {
  String toUsagePercent() => switch (this) {
    final double value => '${value.round()}%',
    null => PlanUsageGlyphs.unknown,
  };
}

/// Una hora como la escribe el bloque, siempre en 24 h: «02:40» si es hoy,
/// «Fri 09:00» si es otro día.
extension PlanUsageClock on DateTime {
  String toUsageClock(String locale) {
    final today = DateTime.now();
    final isToday =
        year == today.year && month == today.month && day == today.day;
    return isToday
        ? DateFormat.Hm(locale).format(this)
        : DateFormat('EEE HH:mm', locale).format(this);
  }
}

/// Una hora que puede faltar: «—» si no se sabe.
extension PlanUsageOptionalClock on DateTime? {
  String toUsageClockOrUnknown(String locale) =>
      this?.toUsageClock(locale) ?? PlanUsageGlyphs.unknown;
}

/// Dólares redondos, como en «$41/$50».
extension PlanUsageDollars on double? {
  String toDollars() => switch (this) {
    final double value => '\$${value.round()}',
    null => PlanUsageGlyphs.unknown,
  };
}

/// Los textos de una cuenta ya resuelta.
extension PlanUsageLineText on PlanUsageLine {
  /// La línea de abajo de la cuenta desplegada: «resets 02:40 · Fri 09:00»,
  /// «$41/$50», o vacío.
  String toFootnote(AppLocalizations t, String locale) => switch (footnote) {
    .resets => t.usageResets(
      resetTimes
          .map((at) => at.toUsageClock(locale))
          .join(PlanUsageGlyphs.separator),
    ),
    .spent => toSpent(t),
    .none => '',
  };

  /// Lo que va después del nombre en la línea plegada: «until 01:15»,
  /// «$41/$50», o vacío.
  String toFoldedDetail(AppLocalizations t, String locale) =>
      switch (foldedDetail) {
        .fullUntil => t.usageUntil(fullUntil.toUsageClockOrUnknown(locale)),
        .spent => toSpent(t),
        .none => '',
      };

  String toSpent(AppLocalizations t) =>
      t.usageSpent(spentUsed.toDollars(), spentLimit.toDollars());

  /// «12% · 40%», y con números viejos la hora de la última lectura al
  /// final («82% · 18:10»).
  String toFoldedValues(String locale) => [
    ...meters.map((meter) => meter.percent.toUsagePercent()),
    if (stale) readAt.toUsageClockOrUnknown(locale),
  ].join(PlanUsageGlyphs.separator);

  /// «no data since 18:10».
  String toStaleNote(AppLocalizations t, String locale) =>
      t.usageNoDataSince(readAt.toUsageClockOrUnknown(locale));
}
