/// El trazo de una arista: `-->` lleno, `-.->` punteado, `==>` grueso, y
/// `~~~` invisible (solo ordena, no se dibuja).
enum FlowchartEdgeStroke { solid, dotted, thick, invisible }

/// Una arista del flowchart, en la dirección en que se escribió.
///
/// Transitoria: sale de leer el código de un bloque ```mermaid y nunca se
/// guarda ni se manda, por eso no lleva JSON.
class FlowchartEdge {
  const FlowchartEdge({
    required this.from,
    required this.to,
    this.label = '',
    this.stroke = FlowchartEdgeStroke.solid,
    this.hasArrow = true,
    this.hasStartArrow = false,
  });

  final String from;
  final String to;

  /// El texto de `-->|sí|` o de `-- sí -->`; vacío si no tiene.
  final String label;
  final FlowchartEdgeStroke stroke;

  /// Punta en el destino: `-->` sí, `---` no.
  final bool hasArrow;

  /// Punta también en el origen: `<-->`.
  final bool hasStartArrow;

  bool get isSelfLoop => from == to;

  FlowchartEdge copyWith({
    String? from,
    String? to,
    String? label,
    FlowchartEdgeStroke? stroke,
    bool? hasArrow,
    bool? hasStartArrow,
  }) => FlowchartEdge(
    from: from ?? this.from,
    to: to ?? this.to,
    label: label ?? this.label,
    stroke: stroke ?? this.stroke,
    hasArrow: hasArrow ?? this.hasArrow,
    hasStartArrow: hasStartArrow ?? this.hasStartArrow,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowchartEdge &&
          from == other.from &&
          to == other.to &&
          label == other.label &&
          stroke == other.stroke &&
          hasArrow == other.hasArrow &&
          hasStartArrow == other.hasStartArrow;

  @override
  int get hashCode =>
      Object.hash(from, to, label, stroke, hasArrow, hasStartArrow);
}
