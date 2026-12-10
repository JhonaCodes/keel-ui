import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_edge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_group.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_node.dart';

/// Hacia dónde corre el flujo: `TD`/`TB` hacia abajo, `BT` hacia arriba,
/// `LR` a la derecha y `RL` a la izquierda.
enum FlowchartDirection {
  down,
  up,
  right,
  left;

  /// El flujo corre de costado: las capas son columnas, no filas.
  bool get isHorizontal => this == right || this == left;
}

/// Un flowchart de mermaid ya leído: nodos en el orden en que aparecen,
/// aristas en el orden en que se escribieron y los `subgraph`.
///
/// Transitorio: sale de leer el código de un bloque ```mermaid y nunca se
/// guarda ni se manda, por eso no lleva JSON. Sí lleva `==`: el dibujo ya
/// armado se recuerda por grafo.
class FlowchartGraph {
  const FlowchartGraph({
    this.direction = FlowchartDirection.down,
    this.nodes = const [],
    this.edges = const [],
    this.groups = const [],
  });

  final FlowchartDirection direction;
  final List<FlowchartNode> nodes;
  final List<FlowchartEdge> edges;
  final List<FlowchartGroup> groups;

  FlowchartGraph copyWith({
    FlowchartDirection? direction,
    List<FlowchartNode>? nodes,
    List<FlowchartEdge>? edges,
    List<FlowchartGroup>? groups,
  }) => FlowchartGraph(
    direction: direction ?? this.direction,
    nodes: nodes ?? this.nodes,
    edges: edges ?? this.edges,
    groups: groups ?? this.groups,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowchartGraph &&
          direction == other.direction &&
          CollectionEquality.list(nodes, other.nodes) &&
          CollectionEquality.list(edges, other.edges) &&
          CollectionEquality.list(groups, other.groups);

  @override
  int get hashCode => Object.hash(
    direction,
    Object.hashAll(nodes),
    Object.hashAll(edges),
    Object.hashAll(groups),
  );
}
