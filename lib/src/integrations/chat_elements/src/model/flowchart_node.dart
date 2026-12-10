/// La forma con que se declaró un nodo en mermaid. El dibujo no copia las
/// formas una por una: un rombo gigante o un hexágono no entran en una
/// tarjeta del hilo, así que cada forma se lee como una variante de la
/// misma caja redondeada (ver la presentación del diagrama).
enum FlowchartNodeShape {
  /// `A[texto]`, y también las formas que no tienen variante propia
  /// (paralelogramos, trapecios).
  box,

  /// `A(texto)` y `A[(texto)]`.
  rounded,

  /// `A([texto])`: suele marcar un inicio o un final.
  stadium,

  /// `A((texto))`.
  circle,

  /// `A{texto}` y `A{{texto}}`: una pregunta o una condición.
  decision,

  /// `A[[texto]]`.
  subroutine,

  /// `A>texto]`.
  flag,
}

/// Un nodo del flowchart: su id en el código mermaid, el texto que muestra
/// (con los saltos de línea ya resueltos) y su forma.
///
/// Transitorio: sale de leer el código de un bloque ```mermaid y nunca se
/// guarda ni se manda, por eso no lleva JSON.
class FlowchartNode {
  const FlowchartNode({
    required this.id,
    required this.label,
    this.shape = FlowchartNodeShape.box,
  });

  final String id;
  final String label;
  final FlowchartNodeShape shape;

  FlowchartNode copyWith({
    String? id,
    String? label,
    FlowchartNodeShape? shape,
  }) => FlowchartNode(
    id: id ?? this.id,
    label: label ?? this.label,
    shape: shape ?? this.shape,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowchartNode &&
          id == other.id &&
          label == other.label &&
          shape == other.shape;

  @override
  int get hashCode => Object.hash(id, label, shape);
}
