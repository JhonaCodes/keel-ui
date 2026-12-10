/// Cómo quedó una línea de «qué se hizo» o «qué no»: ✓ hecho, ✗ falló,
/// ○ pendiente, – no se hizo.
enum ClosingMark { done, failed, pending, skipped }

/// De dónde sale una línea: lo que escribió un agente, o la entrega (el PR)
/// que no salió porque la revisión dio NO-GO o el caso se bloqueó.
enum ClosingItemKind { reported, deliveryAfterNoGo, deliveryAfterBlock }

/// Una línea de la tarjeta de cierre: qué y, debajo en tono suave, por qué.
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class ClosingItem {
  const ClosingItem({
    required this.mark,
    required this.text,
    this.why = '',
    this.kind = ClosingItemKind.reported,
  });

  final ClosingMark mark;
  final ClosingItemKind kind;
  final String text;
  final String why;

  ClosingItem copyWith({
    ClosingMark? mark,
    String? text,
    String? why,
    ClosingItemKind? kind,
  }) => ClosingItem(
    mark: mark ?? this.mark,
    text: text ?? this.text,
    why: why ?? this.why,
    kind: kind ?? this.kind,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClosingItem &&
          mark == other.mark &&
          text == other.text &&
          why == other.why &&
          kind == other.kind;

  @override
  int get hashCode => Object.hash(mark, text, why, kind);
}
