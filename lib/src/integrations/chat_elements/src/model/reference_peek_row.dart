/// Una fila del cuerpo de una referencia abierta: una línea del archivo, o
/// el tramo plegado de antes o de después.
///
/// Transitorio: se arma de la referencia abierta en cada dibujo.
sealed class ReferencePeekRow {
  const ReferencePeekRow();
}

/// Una línea del archivo, con su número; resaltada si es la nombrada.
final class ReferencePeekLine extends ReferencePeekRow {
  const ReferencePeekLine({
    required this.number,
    required this.text,
    this.isHit = false,
  });

  final int number;
  final String text;
  final bool isHit;

  ReferencePeekLine copyWith({int? number, String? text, bool? isHit}) =>
      ReferencePeekLine(
        number: number ?? this.number,
        text: text ?? this.text,
        isHit: isHit ?? this.isHit,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferencePeekLine &&
          number == other.number &&
          text == other.text &&
          isHit == other.isHit;

  @override
  int get hashCode => Object.hash(number, text, isHit);
}

/// «162 líneas antes · mostrar» o «88 líneas después · mostrar».
final class ReferencePeekFold extends ReferencePeekRow {
  const ReferencePeekFold({required this.count, required this.isBefore});

  final int count;
  final bool isBefore;

  ReferencePeekFold copyWith({int? count, bool? isBefore}) => ReferencePeekFold(
    count: count ?? this.count,
    isBefore: isBefore ?? this.isBefore,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferencePeekFold &&
          count == other.count &&
          isBefore == other.isBefore;

  @override
  int get hashCode => Object.hash(count, isBefore);
}
