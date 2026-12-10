import 'dart:math' as math;
import 'dart:ui';

import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_edge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_graph.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_group.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_label_lines.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_node.dart';

/// Qué texto del diagrama se mide: cada uno tiene su letra.
enum FlowchartTextRole { node, terminalNode, edgeLabel, groupTitle }

/// El ancho de [text] escrito con la letra de [role]. Lo pone quien tiene la
/// letra a mano (la UI); la geometría solo pregunta.
typedef FlowchartTextMeasure =
    double Function(String text, FlowchartTextRole role);

/// Dónde cae un nodo, con su etiqueta ya cortada en líneas. Un nodo
/// terminal es uno donde el flujo empieza o termina.
typedef FlowchartNodeBox = ({
  FlowchartNode node,
  Rect rect,
  List<String> lines,
  bool isTruncated,
  bool isTerminal,
});

/// Un tramo curvo de una arista: una cúbica de [start] a [end].
typedef FlowchartEdgeSegment = ({
  Offset start,
  Offset control1,
  Offset control2,
  Offset end,
});

/// Una arista ya trazada, en el sentido en que se escribió: la punta va al
/// final del último tramo.
typedef FlowchartEdgeRoute = ({
  List<FlowchartEdgeSegment> segments,
  FlowchartEdgeStroke stroke,
  bool hasArrow,
  bool hasStartArrow,
});

/// La pastilla con el texto de una arista, sobre la arista.
typedef FlowchartLabelBox = ({Rect rect, List<String> lines});

/// La caja de un `subgraph`: rodea a sus nodos y lleva el título arriba.
typedef FlowchartGroupBox = ({FlowchartGroup group, Rect rect});

/// La geometría de un flowchart: dónde va cada nodo, cada arista, cada texto
/// de arista y cada grupo, a tamaño natural (sin escalar). Pura y
/// determinista: el mismo grafo con la misma letra da siempre el mismo
/// dibujo, y los widgets y el pintor solo la recorren.
///
/// Es un Sugiyama acotado: capas por el camino más largo, orden dentro de
/// cada capa por baricentro (varias pasadas, se queda con el de menos
/// cruces), y posiciones por regresión isotónica — cada nodo lo más cerca
/// posible del promedio de sus vecinos sin pisar a nadie. Las aristas que
/// saltan capas pasan por nodos virtuales, y el texto de una arista ocupa
/// uno de ellos con su tamaño real: nunca se monta sobre un nodo.
class FlowchartLayout {
  const FlowchartLayout({
    required this.size,
    this.nodes = const [],
    this.routes = const [],
    this.labels = const [],
    this.groups = const [],
  });

  factory FlowchartLayout.of(
    FlowchartGraph graph,
    FlowchartTextMeasure measure,
  ) => _FlowchartLayering(graph, measure).layout();

  static const nodeFontSize = 11.0;
  static const labelFontSize = 10.0;
  static const groupFontSize = 10.0;
  static const lineHeight = 1.35;
  static const nodeLineHeight = nodeFontSize * lineHeight;
  static const labelLineHeight = labelFontSize * lineHeight;
  static const nodePaddingX = 12.0;
  static const nodePaddingY = 8.0;
  static const labelPaddingX = 7.0;
  static const labelPaddingY = 2.0;

  /// El ◆ de una decisión y su aire hasta el texto.
  static const decisionMarkWidth = 9.0;
  static const decisionMarkGap = 6.0;
  static const groupPadding = 12.0;
  static const groupTitleBand = 18.0;

  final Size size;
  final List<FlowchartNodeBox> nodes;
  final List<FlowchartEdgeRoute> routes;
  final List<FlowchartLabelBox> labels;
  final List<FlowchartGroupBox> groups;

  FlowchartLayout copyWith({
    Size? size,
    List<FlowchartNodeBox>? nodes,
    List<FlowchartEdgeRoute>? routes,
    List<FlowchartLabelBox>? labels,
    List<FlowchartGroupBox>? groups,
  }) => FlowchartLayout(
    size: size ?? this.size,
    nodes: nodes ?? this.nodes,
    routes: routes ?? this.routes,
    labels: labels ?? this.labels,
    groups: groups ?? this.groups,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowchartLayout &&
          size == other.size &&
          CollectionEquality.list(nodes, other.nodes) &&
          CollectionEquality.list(routes, other.routes) &&
          CollectionEquality.list(labels, other.labels) &&
          CollectionEquality.list(groups, other.groups);

  @override
  int get hashCode => Object.hash(
    size,
    Object.hashAll(nodes),
    Object.hashAll(routes),
    Object.hashAll(labels),
    Object.hashAll(groups),
  );
}

/// Un elemento de una capa: un nodo real, un punto de paso de una arista
/// larga (que puede llevar el texto de la arista), o un separador que
/// reserva el lugar de un grupo en una capa donde no tiene nodos.
///
/// "Cross" es el eje a lo ancho de la capa y "rank" el eje del flujo: en
/// `TD` son x e y, en `LR` al revés.
class _Item {
  _Item({
    required this.rank,
    required this.crossSize,
    required this.rankSize,
    required this.chain,
    this.nodeIndex = -1,
    this.labelLines = const [],
    this.isTruncated = false,
    this.sortKey = 0,
  });

  final int rank;
  final double crossSize;
  final double rankSize;

  /// Los grupos que lo contienen, del más externo al más interno.
  final List<String> chain;
  final int nodeIndex;
  final List<String> labelLines;

  /// La etiqueta del nodo no entró entera en sus líneas.
  final bool isTruncated;
  final ups = <_Item>[];
  final downs = <_Item>[];
  int order = 0;
  double cross = 0;
  double sortKey;

  /// Lo que ocupa a su costado un lazo sobre sí mismo.
  double trailingExtra = 0;

  bool get isNode => nodeIndex >= 0;

  /// Un punto de paso que lleva el texto de su arista.
  bool get hasLabel => !isNode && labelLines.isNotEmpty;
}

/// Una arista tal como se acomoda: el camino de elementos por capas, de la
/// capa menor a la mayor. Invertida si en el grafo apunta hacia atrás (un
/// ciclo): se dibuja al revés del camino.
class _Path {
  _Path({required this.edge, required this.items, required this.isReversed});

  final FlowchartEdge edge;
  final List<_Item> items;
  final bool isReversed;
  double startOffset = 0;
  double endOffset = 0;
}

class _FlowchartLayering {
  _FlowchartLayering(this.graph, this.measure);

  final FlowchartGraph graph;
  final FlowchartTextMeasure measure;

  static const _nodeWidthChars = 22;
  static const _nodeMaxLines = 3;
  static const _labelWidthChars = 18;
  static const _labelMaxLines = 2;
  static const _minNodeWidth = 44.0;
  static const _margin = 12.0;
  static const _dummyGap = 10.0;
  static const _selfLoopReach = 26.0;
  static const _orderSweeps = 8;
  static const _placementPasses = 12;
  static const _portStep = 14.0;

  bool get _isHorizontal => graph.direction.isHorizontal;

  /// Entre capas (la mitad: entre dos capas de nodos hay una de paso).
  double get _rankGap => _isHorizontal ? 30 : 20;

  /// Entre dos nodos de la misma capa.
  double get _nodeGap => _isHorizontal ? 14 : 20;

  late final _nodeIndex = {
    for (final (index, node) in graph.nodes.indexed) node.id: index,
  };
  late final _groupById = {for (final group in graph.groups) group.id: group};
  late final _groupOfNode = {
    for (final group in graph.groups)
      for (final id in group.nodeIds) id: group.id,
  };

  FlowchartLayout layout() {
    final drawable = [
      for (final edge in graph.edges)
        if (_nodeIndex.containsKey(edge.from) &&
            _nodeIndex.containsKey(edge.to))
          edge,
    ];
    final links = drawable.where((edge) => !edge.isSelfLoop).toList();
    final reversed = _backEdgesOf(links);
    final ranks = _ranksOf(links, reversed);
    final terminals = _terminalsOf(links);

    final nodeItems = [
      for (final (index, node) in graph.nodes.indexed)
        _nodeItem(index, node, ranks[index], terminals.contains(index)),
    ];
    final paths = [
      for (final (index, edge) in links.indexed)
        _pathOf(edge, nodeItems, reversed.contains(index)),
    ];
    final selfLoops = drawable.where((edge) => edge.isSelfLoop).toList();
    for (final loop in selfLoops) {
      final item = nodeItems[_nodeIndex[loop.from] ?? 0];
      item.trailingExtra = math.max(
        item.trailingExtra,
        _selfLoopReach + _labelExtent(loop.label),
      );
    }

    final layers = _layersOf([...nodeItems, ...paths.expand(_innerItems)]);
    _addGroupSpacers(layers, nodeItems);
    _order(layers);
    _place(layers);
    _clearGroupBoxes(layers);
    final rankPositions = _rankPositionsOf(layers, nodeItems);
    final geometry = _Geometry(
      direction: graph.direction,
      rankExtent: rankPositions.extent,
    );

    final nodes = [
      for (final item in nodeItems)
        _nodeBox(item, rankPositions.at(item.rank), geometry, terminals),
    ];
    _assignPorts(paths, nodeItems);
    final routes = [
      for (final path in paths)
        if (path.edge.stroke != FlowchartEdgeStroke.invisible)
          _routeOf(path, rankPositions, geometry),
      for (final loop in selfLoops)
        _selfLoopRoute(
          loop,
          nodeItems[_nodeIndex[loop.from] ?? 0],
          rankPositions,
          geometry,
        ),
    ];
    final labels = [
      for (final path in paths)
        for (final item in _innerItems(path))
          if (item.hasLabel) _labelBox(item, rankPositions, geometry),
      for (final loop in selfLoops)
        if (loop.label.isNotEmpty)
          _selfLoopLabel(
            loop,
            nodeItems[_nodeIndex[loop.from] ?? 0],
            rankPositions,
            geometry,
          ),
    ];
    final groups = _groupBoxes(nodes);
    return _framed(nodes, routes, labels, groups);
  }

  /// Las aristas que cierran un ciclo: se acomodan al revés para que las
  /// capas tengan un orden.
  Set<int> _backEdgesOf(List<FlowchartEdge> links) {
    final outgoing = List.generate(graph.nodes.length, (_) => <int>[]);
    final incoming = List.filled(graph.nodes.length, 0);
    for (final (index, edge) in links.indexed) {
      outgoing[_nodeIndex[edge.from] ?? 0].add(index);
      incoming[_nodeIndex[edge.to] ?? 0]++;
    }
    final state = List.filled(graph.nodes.length, 0);
    final back = <int>{};
    void visit(int node) {
      state[node] = 1;
      for (final index in outgoing[node]) {
        final next = _nodeIndex[links[index].to] ?? 0;
        switch (state[next]) {
          case 1:
            back.add(index);
          case 0:
            visit(next);
        }
      }
      state[node] = 2;
    }

    final roots = [
      ...Iterable.generate(graph.nodes.length).where((i) => incoming[i] == 0),
      ...Iterable.generate(graph.nodes.length),
    ];
    for (final root in roots) {
      if (state[root] == 0) visit(root);
    }
    return back;
  }

  /// La capa de cada nodo, de a dos (la capa impar del medio es la de paso
  /// de las aristas y de sus textos): primero el camino más largo desde los
  /// orígenes, después cada origen baja hasta justo antes del primero de sus
  /// destinos, para que un origen suelto no quede lejos de donde llega.
  List<int> _ranksOf(List<FlowchartEdge> links, Set<int> reversed) {
    final count = graph.nodes.length;
    final successors = List.generate(count, (_) => <int>[]);
    final indegree = List.filled(count, 0);
    for (final (index, edge) in links.indexed) {
      final (from, to) = reversed.contains(index)
          ? (edge.to, edge.from)
          : (edge.from, edge.to);
      successors[_nodeIndex[from] ?? 0].add(_nodeIndex[to] ?? 0);
      indegree[_nodeIndex[to] ?? 0]++;
    }
    final queue = [
      for (var node = 0; node < count; node++)
        if (indegree[node] == 0) node,
    ];
    final sources = queue.toSet();
    final topological = <int>[];
    final ranks = List.filled(count, 0);
    while (queue.isNotEmpty) {
      final node = queue.removeAt(0);
      topological.add(node);
      for (final next in successors[node]) {
        ranks[next] = math.max(ranks[next], ranks[node] + 2);
        if (--indegree[next] == 0) queue.add(next);
      }
    }
    for (final node in topological.reversed) {
      if (!sources.contains(node) || successors[node].isEmpty) continue;
      final nearest = successors[node]
          .map((next) => ranks[next])
          .reduce(math.min);
      ranks[node] = math.max(ranks[node], nearest - 2);
    }
    return ranks;
  }

  /// Donde el flujo empieza o termina: sin entradas o sin salidas.
  Set<int> _terminalsOf(List<FlowchartEdge> links) {
    final visible = links.where(
      (edge) => edge.stroke != FlowchartEdgeStroke.invisible,
    );
    if (visible.isEmpty) return const {};
    final sources = {for (final edge in visible) _nodeIndex[edge.from]};
    final targets = {for (final edge in visible) _nodeIndex[edge.to]};
    return {
      for (var node = 0; node < graph.nodes.length; node++)
        if (!sources.contains(node) || !targets.contains(node)) node,
    };
  }

  List<String> _chainOf(String groupId) {
    final chain = <String>[];
    var current = _groupById[groupId];
    while (current != null && !chain.contains(current.id)) {
      chain.insert(0, current.id);
      current = _groupById[current.parentId];
    }
    return chain;
  }

  List<String> _chainOfNode(String nodeId) =>
      _chainOf(_groupOfNode[nodeId] ?? '');

  _Item _nodeItem(int index, FlowchartNode node, int rank, bool isTerminal) {
    final wrapped = node.label.toFlowchartLines(
      width: _nodeWidthChars,
      maxLines: _nodeMaxLines,
    );
    final role = isTerminal
        ? FlowchartTextRole.terminalNode
        : FlowchartTextRole.node;
    final textWidth = wrapped.lines
        .map((line) => measure(line, role))
        .fold(0.0, math.max);
    final mark = node.shape == FlowchartNodeShape.decision
        ? FlowchartLayout.decisionMarkWidth + FlowchartLayout.decisionMarkGap
        : 0.0;
    final height =
        wrapped.lines.length * FlowchartLayout.nodeLineHeight +
        FlowchartLayout.nodePaddingY * 2;
    final width = math.max(
      _minNodeWidth,
      (textWidth + mark + FlowchartLayout.nodePaddingX * 2).ceilToDouble() + 1,
    );
    final squared = node.shape == FlowchartNodeShape.circle
        ? math.max(width, height)
        : width;
    return _Item(
      rank: rank,
      crossSize: _isHorizontal ? height : squared,
      rankSize: _isHorizontal ? squared : height,
      chain: _chainOfNode(node.id),
      nodeIndex: index,
      labelLines: wrapped.lines,
      isTruncated: wrapped.isTruncated,
      sortKey: index.toDouble(),
    );
  }

  Size _labelSize(String label) {
    final lines = _labelLinesOf(label);
    final textWidth = lines
        .map((line) => measure(line, FlowchartTextRole.edgeLabel))
        .fold(0.0, math.max);
    return Size(
      (textWidth + FlowchartLayout.labelPaddingX * 2).ceilToDouble() + 1,
      lines.length * FlowchartLayout.labelLineHeight +
          FlowchartLayout.labelPaddingY * 2,
    );
  }

  List<String> _labelLinesOf(String label) => label
      .toFlowchartLines(width: _labelWidthChars, maxLines: _labelMaxLines)
      .lines;

  /// Lo que ocupa a lo ancho de la capa el texto de un lazo.
  double _labelExtent(String label) {
    if (label.isEmpty) return 0;
    final size = _labelSize(label);
    return 4 + (_isHorizontal ? size.height : size.width);
  }

  /// El camino de una arista por las capas, con un punto de paso en cada
  /// capa intermedia. El del medio de las capas de paso lleva el texto.
  _Path _pathOf(FlowchartEdge edge, List<_Item> nodeItems, bool isReversed) {
    final (fromId, toId) = isReversed
        ? (edge.to, edge.from)
        : (edge.from, edge.to);
    final from = nodeItems[_nodeIndex[fromId] ?? 0];
    final to = nodeItems[_nodeIndex[toId] ?? 0];
    final span = to.rank - from.rank;
    final labelRank = from.rank + 1 + 2 * ((span ~/ 2 - 1) ~/ 2);
    final hasLabel =
        edge.label.isNotEmpty && edge.stroke != FlowchartEdgeStroke.invisible;
    final chain = _commonChain(from.chain, to.chain);
    final key = (from.sortKey + to.sortKey) / 2;
    final items = [
      from,
      for (var rank = from.rank + 1; rank < to.rank; rank++)
        if (hasLabel && rank == labelRank)
          _labelItem(rank, edge.label, chain, key)
        else
          _Item(
            rank: rank,
            crossSize: 0,
            rankSize: 0,
            chain: chain,
            sortKey: key,
          ),
      to,
    ];
    for (var index = 1; index < items.length; index++) {
      items[index - 1].downs.add(items[index]);
      items[index].ups.add(items[index - 1]);
    }
    return _Path(edge: edge, items: items, isReversed: isReversed);
  }

  _Item _labelItem(int rank, String label, List<String> chain, double key) {
    final size = _labelSize(label);
    return _Item(
      rank: rank,
      crossSize: _isHorizontal ? size.height : size.width,
      rankSize: _isHorizontal ? size.width : size.height,
      chain: chain,
      labelLines: _labelLinesOf(label),
      sortKey: key,
    );
  }

  static Iterable<_Item> _innerItems(_Path path) =>
      path.items.sublist(1, path.items.length - 1);

  /// Los grupos que comparten dos cadenas, desde afuera.
  static List<String> _commonChain(List<String> a, List<String> b) {
    var shared = 0;
    while (shared < a.length && shared < b.length && a[shared] == b[shared]) {
      shared++;
    }
    return a.sublist(0, shared);
  }

  static List<List<_Item>> _layersOf(List<_Item> items) {
    final last = items.map((item) => item.rank).fold(0, math.max);
    final layers = List.generate(last + 1, (_) => <_Item>[]);
    for (final item in items) {
      layers[item.rank].add(item..order = layers[item.rank].length);
    }
    return layers;
  }

  /// Un grupo que cruza una capa sin tener nodos en ella deja ahí un
  /// separador: así ningún nodo de afuera queda dibujado adentro de su caja.
  void _addGroupSpacers(List<List<_Item>> layers, List<_Item> nodeItems) {
    for (final group in graph.groups) {
      final members = nodeItems.where((item) => item.chain.contains(group.id));
      if (members.isEmpty) continue;
      final low = members.map((item) => item.rank).reduce(math.min);
      final high = members.map((item) => item.rank).reduce(math.max);
      final key =
          members.map((item) => item.sortKey).reduce((a, b) => a + b) /
          members.length;
      for (var rank = low; rank <= high; rank++) {
        if (layers[rank].any((item) => item.chain.contains(group.id))) {
          continue;
        }
        layers[rank].add(
          _Item(
            rank: rank,
            crossSize: 0,
            rankSize: 0,
            chain: _chainOf(group.id),
            sortKey: key,
          ),
        );
      }
    }
  }

  /// El orden dentro de cada capa: baricentro de los vecinos, bajando y
  /// subiendo, con los grupos siempre juntos. Se queda con la pasada de
  /// menos cruces.
  void _order(List<List<_Item>> layers) {
    for (final layer in layers) {
      _sortLayer(layer);
    }
    var best = _crossingsOf(layers);
    var bestOrder = [for (final layer in layers) List.of(layer)];
    for (var sweep = 0; sweep < _orderSweeps && best > 0; sweep++) {
      final isDown = sweep.isEven;
      final indices = isDown
          ? Iterable.generate(layers.length - 1, (index) => index + 1)
          : Iterable.generate(
              layers.length - 1,
              (index) => layers.length - 2 - index,
            );
      for (final rank in indices) {
        for (final item in layers[rank]) {
          final neighbors = isDown ? item.ups : item.downs;
          item.sortKey = neighbors.isEmpty
              ? item.order.toDouble()
              : neighbors.map((other) => other.order).reduce((a, b) => a + b) /
                    neighbors.length;
        }
        _sortLayer(layers[rank]);
      }
      final crossings = _crossingsOf(layers);
      if (crossings < best) {
        best = crossings;
        bestOrder = [for (final layer in layers) List.of(layer)];
      }
    }
    for (final (rank, layer) in bestOrder.indexed) {
      layers[rank]
        ..clear()
        ..addAll(layer);
      for (final (index, item) in layer.indexed) {
        item.order = index;
      }
    }
  }

  static void _sortLayer(List<_Item> layer) {
    final sorted = _clustered(layer, 0);
    layer
      ..clear()
      ..addAll(sorted);
    for (final (index, item) in layer.indexed) {
      item.order = index;
    }
  }

  /// Ordena por la clave y junta los de un mismo grupo (a cada
  /// profundidad), con el grupo en el lugar del promedio de sus miembros.
  static List<_Item> _clustered(List<_Item> items, int depth) {
    final units = <({double key, int first, List<_Item> items})>[];
    final groupUnits = <String, List<_Item>>{};
    for (final item in items) {
      if (item.chain.length <= depth) {
        units.add((key: item.sortKey, first: item.order, items: [item]));
      } else {
        groupUnits.putIfAbsent(item.chain[depth], () => []).add(item);
      }
    }
    for (final members in groupUnits.values) {
      units.add((
        key:
            members.map((item) => item.sortKey).reduce((a, b) => a + b) /
            members.length,
        first: members.map((item) => item.order).reduce(math.min),
        items: _clustered(members, depth + 1),
      ));
    }
    units.sort(
      (a, b) => switch (a.key.compareTo(b.key)) {
        0 => a.first.compareTo(b.first),
        final byKey => byKey,
      },
    );
    return [for (final unit in units) ...unit.items];
  }

  static int _crossingsOf(List<List<_Item>> layers) {
    var total = 0;
    for (final layer in layers) {
      final links = [
        for (final item in layer)
          for (final next in item.downs) (item.order, next.order),
      ];
      for (var i = 0; i < links.length; i++) {
        for (var j = i + 1; j < links.length; j++) {
          if ((links[i].$1 - links[j].$1) * (links[i].$2 - links[j].$2) < 0) {
            total++;
          }
        }
      }
    }
    return total;
  }

  /// La distancia mínima entre los centros de dos vecinos de capa: sus
  /// mitades, el aire, y el borde de cada grupo que se cierra o se abre
  /// entre ellos.
  double _separation(_Item left, _Item right) {
    var shared = 0;
    while (shared < left.chain.length &&
        shared < right.chain.length &&
        left.chain[shared] == right.chain[shared]) {
      shared++;
    }
    final closing = left.chain.length - shared;
    final opening = right.chain.length - shared;
    final titleBand = _isHorizontal ? FlowchartLayout.groupTitleBand : 0.0;
    final gap = left.isNode && right.isNode ? _nodeGap : _dummyGap;
    return left.crossSize / 2 +
        left.trailingExtra +
        right.crossSize / 2 +
        gap +
        closing * FlowchartLayout.groupPadding +
        opening * (FlowchartLayout.groupPadding + titleBand);
  }

  /// Las posiciones a lo ancho de cada capa: cada elemento va al promedio de
  /// sus vecinos de la capa de arriba (o de abajo, o de las dos), y los que
  /// quedarían encimados se reparten lo mínimo para no pisarse.
  void _place(List<List<_Item>> layers) {
    for (final layer in layers) {
      var position = 0.0;
      for (final (index, item) in layer.indexed) {
        if (index > 0) position += _separation(layer[index - 1], item);
        item.cross = position;
      }
      final middle = position / 2;
      for (final item in layer) {
        item.cross -= middle;
      }
    }
    for (var pass = 0; pass < _placementPasses; pass++) {
      final usesUps = pass.isEven || pass >= _placementPasses - 2;
      final usesDowns = pass.isOdd || pass >= _placementPasses - 2;
      final ordered = pass.isEven ? layers : layers.reversed;
      for (final layer in ordered) {
        _placeLayer(layer, usesUps: usesUps, usesDowns: usesDowns);
      }
    }
  }

  void _placeLayer(
    List<_Item> layer, {
    required bool usesUps,
    required bool usesDowns,
  }) {
    if (layer.isEmpty) return;
    final desired = <double>[];
    final weights = <double>[];
    for (final item in layer) {
      final neighbors = [
        if (usesUps) ...item.ups,
        if (usesDowns) ...item.downs,
      ];
      if (neighbors.isEmpty) {
        desired.add(item.cross);
        weights.add(0.05);
        continue;
      }
      // Una arista larga pesa más entre sus puntos de paso: así baja recta.
      final linkWeights = [
        for (final other in neighbors)
          !item.isNode && !other.isNode ? 4.0 : 1.0,
      ];
      final total = linkWeights.reduce((a, b) => a + b);
      desired.add(
        Iterable.generate(
              neighbors.length,
              (index) => neighbors[index].cross * linkWeights[index],
            ).reduce((a, b) => a + b) /
            total,
      );
      weights.add(total);
    }
    final gaps = [
      for (var index = 1; index < layer.length; index++)
        _separation(layer[index - 1], layer[index]),
    ];
    final placed = _closestInOrder(desired, weights, gaps);
    for (final (index, item) in layer.indexed) {
      item.cross = placed[index];
    }
  }

  /// Las posiciones más cercanas (mínimos cuadrados con peso) a [desired]
  /// que respetan el orden y la separación mínima [gaps] entre vecinos:
  /// restando la separación acumulada queda una regresión isotónica, que se
  /// resuelve juntando bloques vecinos que se cruzan (pool adjacent
  /// violators).
  static List<double> _closestInOrder(
    List<double> desired,
    List<double> weights,
    List<double> gaps,
  ) {
    final offsets = [0.0];
    for (final gap in gaps) {
      offsets.add(offsets.last + gap);
    }
    final blocks = <({double value, double weight, int count})>[];
    for (var index = 0; index < desired.length; index++) {
      var block = (
        value: desired[index] - offsets[index],
        weight: weights[index],
        count: 1,
      );
      while (blocks.isNotEmpty && blocks.last.value > block.value) {
        final previous = blocks.removeLast();
        final weight = previous.weight + block.weight;
        block = (
          value:
              (previous.value * previous.weight + block.value * block.weight) /
              weight,
          weight: weight,
          count: previous.count + block.count,
        );
      }
      blocks.add(block);
    }
    return [
      for (final block in blocks)
        for (var step = 0; step < block.count; step++) block.value,
    ].indexed.map((entry) => entry.$2 + offsets[entry.$1]).toList();
  }

  /// La caja de un grupo es un rectángulo que abarca todas sus capas: un
  /// nodo de afuera que en su capa quedó al lado del grupo puede caer dentro
  /// de la caja por lo que ocupan los miembros de otras capas. Acá se lo
  /// corre hacia afuera (y a sus vecinos, si hace falta), de adentro hacia
  /// afuera de los grupos anidados.
  void _clearGroupBoxes(List<List<_Item>> layers) {
    final pad = FlowchartLayout.groupPadding;
    final lead = pad + (_isHorizontal ? FlowchartLayout.groupTitleBand : 0);
    final spans = <String, ({double start, double end})>{};
    final byDepth = [...graph.groups]
      ..sort((a, b) => _chainOf(b.id).length.compareTo(_chainOf(a.id).length));
    for (final group in byDepth) {
      final members = [
        for (final layer in layers)
          for (final item in layer)
            if (item.isNode && item.chain.contains(group.id)) item,
      ];
      if (members.isEmpty) continue;
      final children = [
        for (final child in graph.groups)
          if (child.parentId == group.id) ?spans[child.id],
      ];
      final span = (
        start:
            [
              ...members.map((item) => item.cross - item.crossSize / 2),
              ...children.map((child) => child.start),
            ].reduce(math.min) -
            lead,
        end:
            [
              ...members.map(
                (item) => item.cross + item.crossSize / 2 + item.trailingExtra,
              ),
              ...children.map((child) => child.end),
            ].reduce(math.max) +
            pad,
      );
      spans[group.id] = span;
      final low = members.map((item) => item.rank).reduce(math.min);
      final high = members.map((item) => item.rank).reduce(math.max);
      for (var rank = low; rank <= high; rank++) {
        _pushOutside(layers[rank], group.id, span);
      }
    }
  }

  void _pushOutside(
    List<_Item> layer,
    String groupId,
    ({double start, double end}) span,
  ) {
    final inside = [
      for (final (index, item) in layer.indexed)
        if (item.chain.contains(groupId)) index,
    ];
    if (inside.isEmpty) return;
    var limit = span.start;
    for (var index = inside.first - 1; index >= 0; index--) {
      final item = layer[index];
      final farthest =
          limit -
          (item.isNode ? _nodeGap : _dummyGap) -
          item.crossSize / 2 -
          item.trailingExtra;
      if (item.cross <= farthest) break;
      item.cross = farthest;
      limit = item.cross - item.crossSize / 2;
    }
    limit = span.end;
    for (var index = inside.last + 1; index < layer.length; index++) {
      final item = layer[index];
      final nearest =
          limit + (item.isNode ? _nodeGap : _dummyGap) + item.crossSize / 2;
      if (item.cross >= nearest) break;
      item.cross = nearest;
      limit = item.cross + item.crossSize / 2 + item.trailingExtra;
    }
  }

  /// Dónde cae el centro de cada capa a lo largo del flujo, dejando lugar
  /// para el borde y el título de los grupos que empiezan o terminan ahí.
  _RankPositions _rankPositionsOf(
    List<List<_Item>> layers,
    List<_Item> nodeItems,
  ) {
    final thickness = [
      for (final layer in layers)
        layer.map((item) => item.rankSize).fold(0.0, math.max),
    ];
    final before = List.filled(layers.length, 0.0);
    final after = List.filled(layers.length, 0.0);
    final pad = FlowchartLayout.groupPadding;
    final band = FlowchartLayout.groupTitleBand;
    final spans = {
      for (final group in graph.groups) group.id: _rankSpanOf(group, nodeItems),
    };
    for (final MapEntry(key: id, value: span) in spans.entries) {
      if (span == null) continue;
      final chain = _chainOf(id);
      final openingHere = chain.where((other) => spans[other]?.$1 == span.$1);
      final closingHere = chain.where((other) => spans[other]?.$2 == span.$2);
      final (lead, trail) = switch (graph.direction) {
        FlowchartDirection.down => (pad + band, pad),
        FlowchartDirection.up => (pad, pad + band),
        FlowchartDirection.right || FlowchartDirection.left => (pad, pad),
      };
      before[span.$1] = math.max(before[span.$1], openingHere.length * lead);
      after[span.$2] = math.max(after[span.$2], closingHere.length * trail);
    }
    final centers = <double>[];
    for (var rank = 0; rank < layers.length; rank++) {
      centers.add(
        rank == 0
            ? before[0] + thickness[0] / 2
            : centers.last +
                  thickness[rank - 1] / 2 +
                  after[rank - 1] +
                  _rankGap +
                  before[rank] +
                  thickness[rank] / 2,
      );
    }
    return _RankPositions(
      centers: centers,
      extent: centers.last + thickness.last / 2 + after.last,
    );
  }

  (int, int)? _rankSpanOf(FlowchartGroup group, List<_Item> nodeItems) {
    final ranks = nodeItems
        .where((item) => item.chain.contains(group.id))
        .map((item) => item.rank);
    if (ranks.isEmpty) return null;
    return (ranks.reduce(math.min), ranks.reduce(math.max));
  }

  FlowchartNodeBox _nodeBox(
    _Item item,
    double rankCenter,
    _Geometry geometry,
    Set<int> terminals,
  ) => (
    node: graph.nodes[item.nodeIndex],
    rect: geometry.rectOf(
      item.cross,
      rankCenter,
      item.crossSize,
      item.rankSize,
    ),
    lines: item.labelLines,
    isTruncated: item.isTruncated,
    isTerminal: terminals.contains(item.nodeIndex),
  );

  /// Las aristas que salen de un nodo se reparten a lo ancho de su borde,
  /// ordenadas por dónde está el otro extremo: no se cruzan al salir. Lo
  /// mismo con las que llegan.
  void _assignPorts(List<_Path> paths, List<_Item> nodeItems) {
    final leaving = <_Item, List<_Path>>{};
    final arriving = <_Item, List<_Path>>{};
    for (final path in paths) {
      leaving.putIfAbsent(path.items.first, () => []).add(path);
      arriving.putIfAbsent(path.items.last, () => []).add(path);
    }
    for (final MapEntry(key: item, value: group) in leaving.entries) {
      group.sort((a, b) => a.items[1].cross.compareTo(b.items[1].cross));
      for (final (index, path) in group.indexed) {
        path.startOffset = _portOffset(index, group.length, item.crossSize);
      }
    }
    for (final MapEntry(key: item, value: group) in arriving.entries) {
      group.sort(
        (a, b) => a.items[a.items.length - 2].cross.compareTo(
          b.items[b.items.length - 2].cross,
        ),
      );
      for (final (index, path) in group.indexed) {
        path.endOffset = _portOffset(index, group.length, item.crossSize);
      }
    }
  }

  static double _portOffset(int index, int count, double crossSize) {
    if (count < 2) return 0;
    final span = math.min(crossSize * 0.6, (count - 1) * _portStep);
    return -span / 2 + span * index / (count - 1);
  }

  FlowchartEdgeRoute _routeOf(
    _Path path,
    _RankPositions ranks,
    _Geometry geometry,
  ) {
    final first = path.items.first;
    final last = path.items.last;
    final points = [
      (
        cross: first.cross + path.startOffset,
        rank: ranks.at(first.rank) + first.rankSize / 2,
      ),
      for (final item in _innerItems(path))
        (cross: item.cross, rank: ranks.at(item.rank)),
      (
        cross: last.cross + path.endOffset,
        rank: ranks.at(last.rank) - last.rankSize / 2,
      ),
    ];
    final segments = [
      for (var index = 1; index < points.length; index++)
        geometry.curveOf(points[index - 1], points[index]),
    ];
    return (
      segments: path.isReversed
          ? segments.reversed.map(_Geometry.reversedSegment).toList()
          : segments,
      stroke: path.edge.stroke,
      hasArrow: path.edge.hasArrow,
      hasStartArrow: path.edge.hasStartArrow,
    );
  }

  /// Un lazo de un nodo sobre sí mismo: sale y vuelve por su costado.
  FlowchartEdgeRoute _selfLoopRoute(
    FlowchartEdge loop,
    _Item item,
    _RankPositions ranks,
    _Geometry geometry,
  ) {
    final side = item.cross + item.crossSize / 2;
    final center = ranks.at(item.rank);
    final quarter = item.rankSize / 4;
    return (
      segments: [
        (
          start: geometry.pointOf(side, center - quarter),
          control1: geometry.pointOf(
            side + _selfLoopReach,
            center - quarter * 2,
          ),
          control2: geometry.pointOf(
            side + _selfLoopReach,
            center + quarter * 2,
          ),
          end: geometry.pointOf(side, center + quarter),
        ),
      ],
      stroke: loop.stroke,
      hasArrow: loop.hasArrow,
      hasStartArrow: loop.hasStartArrow,
    );
  }

  FlowchartLabelBox _labelBox(
    _Item item,
    _RankPositions ranks,
    _Geometry geometry,
  ) => (
    rect: geometry.rectOf(
      item.cross,
      ranks.at(item.rank),
      item.crossSize,
      item.rankSize,
    ),
    lines: item.labelLines,
  );

  FlowchartLabelBox _selfLoopLabel(
    FlowchartEdge loop,
    _Item item,
    _RankPositions ranks,
    _Geometry geometry,
  ) {
    final size = _labelSize(loop.label);
    final crossSize = _isHorizontal ? size.height : size.width;
    return (
      rect: geometry.rectOf(
        item.cross + item.crossSize / 2 + _selfLoopReach + 4 + crossSize / 2,
        ranks.at(item.rank),
        crossSize,
        _isHorizontal ? size.width : size.height,
      ),
      lines: _labelLinesOf(loop.label),
    );
  }

  /// La caja de cada grupo: sus nodos y sus subgrupos, con aire alrededor y
  /// la franja del título arriba. De adentro hacia afuera.
  List<FlowchartGroupBox> _groupBoxes(List<FlowchartNodeBox> nodes) {
    final rects = <String, Rect>{};
    final byDepth = [...graph.groups]
      ..sort((a, b) => _chainOf(b.id).length.compareTo(_chainOf(a.id).length));
    for (final group in byDepth) {
      final inside = [
        for (final box in nodes)
          if (_groupOfNode[box.node.id] == group.id) box.rect,
        for (final child in graph.groups)
          if (child.parentId == group.id) ?rects[child.id],
      ];
      if (inside.isEmpty) continue;
      final bounds = inside
          .reduce((a, b) => a.expandToInclude(b))
          .inflate(FlowchartLayout.groupPadding);
      rects[group.id] = Rect.fromLTRB(
        bounds.left,
        bounds.top - FlowchartLayout.groupTitleBand,
        bounds.right,
        bounds.bottom,
      );
    }
    return [
      for (final group in graph.groups)
        if (rects[group.id] case final rect?) (group: group, rect: rect),
    ];
  }

  /// Todo corrido para que el dibujo empiece en el margen, y el tamaño
  /// natural que ocupa.
  FlowchartLayout _framed(
    List<FlowchartNodeBox> nodes,
    List<FlowchartEdgeRoute> routes,
    List<FlowchartLabelBox> labels,
    List<FlowchartGroupBox> groups,
  ) {
    final rects = [
      ...nodes.map((box) => box.rect),
      ...labels.map((box) => box.rect),
      ...groups.map((box) => box.rect),
      for (final route in routes)
        for (final segment in route.segments) ...[
          Rect.fromPoints(segment.start, segment.end),
          Rect.fromPoints(segment.control1, segment.control2),
        ],
    ];
    if (rects.isEmpty) return const FlowchartLayout(size: Size.zero);
    final bounds = rects.reduce((a, b) => a.expandToInclude(b));
    final shift = Offset(_margin - bounds.left, _margin - bounds.top);
    return FlowchartLayout(
      size: Size(bounds.width + _margin * 2, bounds.height + _margin * 2),
      nodes: [
        for (final box in nodes)
          (
            node: box.node,
            rect: box.rect.shift(shift),
            lines: box.lines,
            isTruncated: box.isTruncated,
            isTerminal: box.isTerminal,
          ),
      ],
      routes: [
        for (final route in routes)
          (
            segments: [
              for (final segment in route.segments)
                (
                  start: segment.start + shift,
                  control1: segment.control1 + shift,
                  control2: segment.control2 + shift,
                  end: segment.end + shift,
                ),
            ],
            stroke: route.stroke,
            hasArrow: route.hasArrow,
            hasStartArrow: route.hasStartArrow,
          ),
      ],
      labels: [
        for (final box in labels)
          (rect: box.rect.shift(shift), lines: box.lines),
      ],
      groups: [
        for (final box in groups)
          (group: box.group, rect: box.rect.shift(shift)),
      ],
    );
  }
}

/// El centro de cada capa a lo largo del flujo, y cuánto mide el flujo.
class _RankPositions {
  const _RankPositions({required this.centers, required this.extent});

  final List<double> centers;
  final double extent;

  double at(int rank) => centers[rank];
}

/// El paso del espacio de capas (a lo ancho, a lo largo) al dibujo, según
/// la dirección del flujo. Es el único lugar que sabe que `LR` es `TD` de
/// costado y `BT` es `TD` dado vuelta.
class _Geometry {
  const _Geometry({required this.direction, required this.rankExtent});

  final FlowchartDirection direction;
  final double rankExtent;

  Offset pointOf(double cross, double rank) => switch (direction) {
    FlowchartDirection.down => Offset(cross, rank),
    FlowchartDirection.up => Offset(cross, rankExtent - rank),
    FlowchartDirection.right => Offset(rank, cross),
    FlowchartDirection.left => Offset(rankExtent - rank, cross),
  };

  Rect rectOf(double cross, double rank, double crossSize, double rankSize) =>
      Rect.fromCenter(
        center: pointOf(cross, rank),
        width: direction.isHorizontal ? rankSize : crossSize,
        height: direction.isHorizontal ? crossSize : rankSize,
      );

  /// Una curva en S entre dos puntos de capas distintas: sale y llega
  /// siguiendo el flujo, así la punta siempre entra derecho al nodo.
  FlowchartEdgeSegment curveOf(
    ({double cross, double rank}) from,
    ({double cross, double rank}) to,
  ) {
    final middle = (from.rank + to.rank) / 2;
    return (
      start: pointOf(from.cross, from.rank),
      control1: pointOf(from.cross, middle),
      control2: pointOf(to.cross, middle),
      end: pointOf(to.cross, to.rank),
    );
  }

  static FlowchartEdgeSegment reversedSegment(FlowchartEdgeSegment segment) => (
    start: segment.end,
    control1: segment.control2,
    control2: segment.control1,
    end: segment.start,
  );
}
