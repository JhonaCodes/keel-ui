/// Qué cuenta un número de «Tests» del cierre.
enum ClosingKpiKind {
  /// Una corrida con fallas: cuántos fallan de cuántos.
  testsFailing,

  /// Una corrida que pasó entera.
  testsPassing,

  /// Mutaciones detectadas de las hechas.
  mutations,

  /// Una métrica de la verificación («1627 unit»).
  metric,
}

/// Un número de «Tests» del cierre, con lo que lo acompaña.
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class ClosingKpi {
  const ClosingKpi({
    required this.kind,
    required this.value,
    this.total = 0,
    this.label = '',
    this.isGood = true,
  });

  final ClosingKpiKind kind;
  final String value;
  final int total;

  /// Qué corrió o qué mide: «test/order», «unit · Regresión».
  final String label;

  /// Verde si salió bien; rojo si no.
  final bool isGood;

  ClosingKpi copyWith({
    ClosingKpiKind? kind,
    String? value,
    int? total,
    String? label,
    bool? isGood,
  }) => ClosingKpi(
    kind: kind ?? this.kind,
    value: value ?? this.value,
    total: total ?? this.total,
    label: label ?? this.label,
    isGood: isGood ?? this.isGood,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClosingKpi &&
          kind == other.kind &&
          value == other.value &&
          total == other.total &&
          label == other.label &&
          isGood == other.isGood;

  @override
  int get hashCode => Object.hash(kind, value, total, label, isGood);
}
