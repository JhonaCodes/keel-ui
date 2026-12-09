import 'package:keel_core/integrations/plan_usage/plan_usage.dart';

/// Un medidor de una cuenta en el bloque «Uso de planes», ya resuelto:
/// cuánto se usó, qué tan lleno está (0 a 1), su nivel y cuándo reinicia.
///
/// Estado transitorio de dibujo, sin `toJson` / `fromJson`.
class PlanUsageMeterLine {
  const PlanUsageMeterLine({
    required this.kind,
    required this.ratio,
    required this.level,
    this.percent,
    this.resetsAt,
  });

  final PlanMeterKind kind;

  /// Null cuando la cuenta no informó este medidor.
  final double? percent;

  /// Lo lleno de la barra, de 0 a 1; vacía si no se sabe.
  final double ratio;

  /// Verde hasta 69 %, alto de 70 a 89 %, crítico desde 90 %.
  final PlanUsageLevel level;

  final DateTime? resetsAt;

  PlanUsageMeterLine copyWith({
    PlanMeterKind? kind,
    double? percent,
    double? ratio,
    PlanUsageLevel? level,
    DateTime? resetsAt,
  }) => PlanUsageMeterLine(
    kind: kind ?? this.kind,
    percent: percent ?? this.percent,
    ratio: ratio ?? this.ratio,
    level: level ?? this.level,
    resetsAt: resetsAt ?? this.resetsAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanUsageMeterLine &&
          kind == other.kind &&
          percent == other.percent &&
          ratio == other.ratio &&
          level == other.level &&
          resetsAt == other.resetsAt;

  @override
  int get hashCode => Object.hash(kind, percent, ratio, level, resetsAt);
}
