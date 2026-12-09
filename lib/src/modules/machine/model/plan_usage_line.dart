import 'package:keel_core/integrations/plan_usage/plan_usage.dart';
import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_folded_detail.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_footnote.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_meter_line.dart';

/// Una cuenta en el bloque «Uso de planes» del sidebar, ya resuelta: sus
/// medidores con nivel, su peor nivel, si está en uso, si los números son
/// viejos, y qué dicen su línea de abajo y su línea plegada.
///
/// Estado transitorio de dibujo: se arma en `PlanAccountsState` y nunca se
/// guarda, así que no lleva `toJson` / `fromJson`.
class PlanUsageLine {
  const PlanUsageLine({
    required this.provider,
    required this.inUse,
    required this.stale,
    required this.meters,
    required this.worstLevel,
    required this.footnote,
    required this.foldedDetail,
    this.accountName,
    this.readAt,
    this.resetTimes = const [],
    this.fullUntil,
    this.spentUsed,
    this.spentLimit,
  });

  final PlanProvider provider;

  /// El nombre de la cuenta cuando el proveedor tiene varias y no es la de
  /// por defecto.
  final String? accountName;

  /// Es la cuenta con la que su proveedor corre los turnos.
  final bool inUse;

  /// Los números son de una lectura anterior: la última falló.
  final bool stale;

  /// Cuándo se leyó bien por última vez.
  final DateTime? readAt;

  /// Los medidores que dice el bloque, en orden.
  final List<PlanUsageMeterLine> meters;

  /// El peor nivel entre [meters]: el color de la línea plegada.
  final PlanUsageLevel worstLevel;

  final PlanUsageFootnote footnote;
  final PlanUsageFoldedDetail foldedDetail;

  /// Cuándo reinicia cada medidor que lo informa.
  final List<DateTime> resetTimes;

  /// Hasta cuándo está llena la sesión, cuando está al 100 %.
  final DateTime? fullUntil;

  /// Dólares gastados y tope, en las cuentas de plata.
  final double? spentUsed;
  final double? spentLimit;

  bool get hasFootnote => footnote != PlanUsageFootnote.none;

  bool get hasFoldedDetail => foldedDetail != PlanUsageFoldedDetail.none;

  PlanUsageLine copyWith({
    PlanProvider? provider,
    String? accountName,
    bool? inUse,
    bool? stale,
    DateTime? readAt,
    List<PlanUsageMeterLine>? meters,
    PlanUsageLevel? worstLevel,
    PlanUsageFootnote? footnote,
    PlanUsageFoldedDetail? foldedDetail,
    List<DateTime>? resetTimes,
    DateTime? fullUntil,
    double? spentUsed,
    double? spentLimit,
  }) => PlanUsageLine(
    provider: provider ?? this.provider,
    accountName: accountName ?? this.accountName,
    inUse: inUse ?? this.inUse,
    stale: stale ?? this.stale,
    readAt: readAt ?? this.readAt,
    meters: meters ?? this.meters,
    worstLevel: worstLevel ?? this.worstLevel,
    footnote: footnote ?? this.footnote,
    foldedDetail: foldedDetail ?? this.foldedDetail,
    resetTimes: resetTimes ?? this.resetTimes,
    fullUntil: fullUntil ?? this.fullUntil,
    spentUsed: spentUsed ?? this.spentUsed,
    spentLimit: spentLimit ?? this.spentLimit,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanUsageLine &&
          provider == other.provider &&
          accountName == other.accountName &&
          inUse == other.inUse &&
          stale == other.stale &&
          readAt == other.readAt &&
          CollectionEquality.list(meters, other.meters) &&
          worstLevel == other.worstLevel &&
          footnote == other.footnote &&
          foldedDetail == other.foldedDetail &&
          CollectionEquality.list(resetTimes, other.resetTimes) &&
          fullUntil == other.fullUntil &&
          spentUsed == other.spentUsed &&
          spentLimit == other.spentLimit;

  @override
  int get hashCode => Object.hash(
    provider,
    accountName,
    inUse,
    stale,
    readAt,
    Object.hashAll(meters),
    worstLevel,
    footnote,
    foldedDetail,
    Object.hashAll(resetTimes),
    fullUntil,
    spentUsed,
    spentLimit,
  );
}
