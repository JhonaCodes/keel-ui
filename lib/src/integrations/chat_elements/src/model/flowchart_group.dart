import 'package:keel_core/shared/collection_equality.dart';

/// Un `subgraph` del flowchart: se dibuja como una caja con título alrededor
/// de sus nodos.
///
/// Transitorio: sale de leer el código de un bloque ```mermaid y nunca se
/// guarda ni se manda, por eso no lleva JSON.
class FlowchartGroup {
  const FlowchartGroup({
    required this.id,
    required this.title,
    this.nodeIds = const [],
    this.parentId = '',
  });

  final String id;
  final String title;

  /// Los nodos que pertenecen directamente a este grupo (no los de un
  /// subgrupo suyo).
  final List<String> nodeIds;

  /// El grupo que lo contiene; vacío si está en la raíz del diagrama.
  final String parentId;

  FlowchartGroup copyWith({
    String? id,
    String? title,
    List<String>? nodeIds,
    String? parentId,
  }) => FlowchartGroup(
    id: id ?? this.id,
    title: title ?? this.title,
    nodeIds: nodeIds ?? this.nodeIds,
    parentId: parentId ?? this.parentId,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowchartGroup &&
          id == other.id &&
          title == other.title &&
          parentId == other.parentId &&
          CollectionEquality.list(nodeIds, other.nodeIds);

  @override
  int get hashCode => Object.hash(id, title, parentId, Object.hashAll(nodeIds));
}
