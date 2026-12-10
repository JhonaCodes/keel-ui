/// Un factor de la confianza del cierre.
enum ClosingFactorKind { tests, coverage, audit, mutations, device }

/// Un factor de la confianza: cuánto aporta (de 0 a 1) y con qué números.
/// Todos los que aplican pesan lo mismo; uno que aplica y no se probó vale
/// cero y baja la confianza, en vez de ignorarse.
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class ClosingFactor {
  const ClosingFactor({
    required this.kind,
    required this.score,
    this.hit = 0,
    this.total = 0,
    this.isTested = true,
  });

  final ClosingFactorKind kind;
  final double score;

  /// Lo que salió bien y de cuánto: «6/6» áreas, «3/3» mutaciones, tests
  /// que pasan de los que corrieron.
  final int hit;
  final int total;

  /// Falso: aplica pero no se probó («—»).
  final bool isTested;

  ClosingFactor copyWith({
    ClosingFactorKind? kind,
    double? score,
    int? hit,
    int? total,
    bool? isTested,
  }) => ClosingFactor(
    kind: kind ?? this.kind,
    score: score ?? this.score,
    hit: hit ?? this.hit,
    total: total ?? this.total,
    isTested: isTested ?? this.isTested,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClosingFactor &&
          kind == other.kind &&
          score == other.score &&
          hit == other.hit &&
          total == other.total &&
          isTested == other.isTested;

  @override
  int get hashCode => Object.hash(kind, score, hit, total, isTested);
}
