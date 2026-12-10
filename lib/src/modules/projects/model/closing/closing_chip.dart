/// Qué es una ficha de «Lo que se tuvo en cuenta».
enum ClosingChipKind {
  agent,
  subagents,
  skill,
  rule,
  document,
  knowledge,
  ticket,
  tool,
  mcpTool,
  keelTool,
}

/// Una ficha de «Lo que se tuvo en cuenta»: el nombre y, en tono apagado,
/// su detalle (el veredicto o el tiempo de un agente, «MCP», cuántas veces
/// se llamó una herramienta).
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class ClosingChip {
  const ClosingChip({
    required this.kind,
    required this.label,
    this.detail = '',
    this.count = 0,
    this.durationMs = 0,
  });

  final ClosingChipKind kind;
  final String label;

  /// El veredicto («GO»), el rol, o la fuente del ticket («Linear»).
  final String detail;

  /// Cuántas llamadas, o cuántos subagentes.
  final int count;

  /// Cuánto trabajó un agente, si no dio veredicto.
  final int durationMs;

  ClosingChip copyWith({
    ClosingChipKind? kind,
    String? label,
    String? detail,
    int? count,
    int? durationMs,
  }) => ClosingChip(
    kind: kind ?? this.kind,
    label: label ?? this.label,
    detail: detail ?? this.detail,
    count: count ?? this.count,
    durationMs: durationMs ?? this.durationMs,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClosingChip &&
          kind == other.kind &&
          label == other.label &&
          detail == other.detail &&
          count == other.count &&
          durationMs == other.durationMs;

  @override
  int get hashCode => Object.hash(kind, label, detail, count, durationMs);
}
