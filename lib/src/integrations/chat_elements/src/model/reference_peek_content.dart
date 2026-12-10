import 'dart:math' as math;

import 'package:keel_core/shared/collection_equality.dart';

/// Qué le hizo el cambio de la sesión (o del mensaje) a la línea nombrada.
enum ReferenceLineChange { none, added, changed }

/// El archivo de una referencia como está ahora en el disco: sus líneas, la
/// línea (o el rango) nombrado y qué le hizo el cambio de la sesión.
///
/// Transitorio: se lee del disco al abrir la referencia y no se serializa.
class ReferencePeekContent {
  const ReferencePeekContent({
    required this.lines,
    this.hitFrom,
    this.hitTo,
    this.lineChange,
  });

  final List<String> lines;

  /// De 1 en adelante. Null si la referencia no nombró una línea.
  final int? hitFrom;
  final int? hitTo;

  /// Null cuando no se puede decir: sin línea nombrada, o un archivo
  /// demasiado grande para compararlo.
  final ReferenceLineChange? lineChange;

  /// Cuántas líneas se ven alrededor de la nombrada, de cada lado.
  static const contextLines = 8;

  ReferencePeekContent copyWith({
    List<String>? lines,
    int? hitFrom,
    int? hitTo,
    ReferenceLineChange? lineChange,
  }) => ReferencePeekContent(
    lines: lines ?? this.lines,
    hitFrom: hitFrom ?? this.hitFrom,
    hitTo: hitTo ?? this.hitTo,
    lineChange: lineChange ?? this.lineChange,
  );

  /// Las líneas que se ven, de 1 en adelante: la nombrada con
  /// [contextLines] de cada lado, o todo hacia el lado que se pidió ver.
  ({int from, int to}) windowOf({
    required bool showBefore,
    required bool showAfter,
  }) {
    final count = lines.length;
    final from = hitFrom ?? 1;
    final to = math.min(hitTo ?? from, count);
    final firstShown = showBefore ? 1 : math.max(1, from - contextLines);
    final lastShown = switch ((showAfter, hitFrom)) {
      (true, _) => count,
      (false, null) => math.min(count, contextLines * 2 + 1),
      (false, _) => math.min(count, to + contextLines),
    };
    return (from: firstShown, to: lastShown);
  }

  bool isHit(int lineNumber) =>
      hitFrom != null &&
      lineNumber >= (hitFrom ?? 0) &&
      lineNumber <= (hitTo ?? hitFrom ?? 0);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferencePeekContent &&
          hitFrom == other.hitFrom &&
          hitTo == other.hitTo &&
          lineChange == other.lineChange &&
          CollectionEquality.list(lines, other.lines);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(lines), hitFrom, hitTo, lineChange);
}
