import 'dart:math' as math;
import 'dart:ui';

import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';

/// Dónde cae un nodo del grafo de impacto.
typedef ImpactNodeBox = ({ImpactNode node, Rect rect});

/// Una arista ya trazada: sale del borde derecho del origen y entra por el
/// izquierdo del destino con una curva en S ([control1], [control2]).
typedef ImpactEdgeCurve = ({
  Offset start,
  Offset control1,
  Offset control2,
  Offset end,
  bool failing,
});

/// La geometría de «Dónde impacta»: tres columnas —lo cambiado, lo que lo
/// usa y los tests— con los nodos repartidos en alto y las aristas ya
/// trazadas. Geometría pura y determinista: el mismo grafo al mismo ancho da
/// siempre el mismo dibujo, y el pintor solo la recorre.
///
/// Las columnas vacías no ocupan lugar: un paso que no leyó nada fuera de lo
/// que cambió va directo de lo cambiado a los tests.
class ImpactGraphLayout {
  const ImpactGraphLayout({
    required this.boxes,
    required this.curves,
    required this.height,
  });

  factory ImpactGraphLayout.of(ImpactGraph graph, double width) {
    final columns = [
      for (final kinds in _columnKinds)
        graph.nodes.where((node) => kinds.contains(node.kind)).toList(),
    ].where((column) => column.isNotEmpty).toList();
    if (columns.isEmpty) {
      return const ImpactGraphLayout(boxes: [], curves: [], height: minHeight);
    }

    final tallest = columns.fold(
      0.0,
      (tallest, column) => math.max(tallest, _stackHeight(column)),
    );
    // Alto según lo que hay: un solo archivo no ocupa un lienzo de 190.
    final height = (tallest + _padding * 2)
        .clamp(_compactHeight, maxHeight)
        .toDouble();
    final gap = math.min(_columnGap, width * 0.09);
    // Cada columna entre un mínimo y un máximo: un nodo solo no se estira a
    // todo el ancho; el grafo queda centrado en la tarjeta.
    final available =
        (width - _padding * 2 - gap * (columns.length - 1)) / columns.length;
    // En una tarjeta angosta manda el ancho que hay, nunca se desborda.
    final columnWidth = available
        .clamp(math.min(_minColumnWidth, available), _maxColumnWidth)
        .toDouble();
    final used = columnWidth * columns.length + gap * (columns.length - 1);
    final inset = math.max(_padding, (width - used) / 2);

    final boxes = <ImpactNodeBox>[];
    for (final (index, column) in columns.indexed) {
      final left = inset + index * (columnWidth + gap);
      // Cada nodo en el centro de su franja: uno solo queda a media altura,
      // dos se abren arriba y abajo, como en el diseño.
      final slot = (height - _padding * 2) / column.length;
      for (final (row, node) in column.indexed) {
        final nodeHeight = _heightOf(node.kind);
        final centerY = _padding + slot * (row + 0.5);
        boxes.add((
          node: node,
          rect: Rect.fromLTWH(
            left,
            centerY - nodeHeight / 2,
            columnWidth,
            nodeHeight,
          ),
        ));
      }
    }

    return ImpactGraphLayout(
      boxes: boxes,
      curves: _curvesOf(graph.edges, boxes),
      height: height,
    );
  }

  /// El alto del lienzo vacío.
  static const minHeight = 72.0;

  /// Lo más alto que crece; más nodos se ven con «+N más».
  static const maxHeight = 420.0;
  static const _compactHeight = 64.0;
  static const _minColumnWidth = 150.0;
  static const _maxColumnWidth = 280.0;
  static const _padding = 10.0;
  static const _columnGap = 80.0;
  static const _rowGap = 12.0;
  static const _fileHeight = 40.0;
  static const _testHeight = 34.0;
  static const _moreHeight = 28.0;

  static const _columnKinds = [
    {ImpactNodeKind.changed},
    {ImpactNodeKind.uses, ImpactNodeKind.moreUses},
    {ImpactNodeKind.testPass, ImpactNodeKind.testFail},
  ];

  final List<ImpactNodeBox> boxes;
  final List<ImpactEdgeCurve> curves;
  final double height;

  static double _heightOf(ImpactNodeKind kind) => switch (kind) {
    ImpactNodeKind.changed || ImpactNodeKind.uses => _fileHeight,
    ImpactNodeKind.testPass || ImpactNodeKind.testFail => _testHeight,
    ImpactNodeKind.moreUses => _moreHeight,
  };

  static double _stackHeight(List<ImpactNode> column) =>
      column.fold(0.0, (sum, node) => sum + _heightOf(node.kind) + _rowGap) -
      _rowGap;

  /// Las aristas, con los puntos de salida y de llegada repartidos en el
  /// borde de cada nodo y ordenados por la altura del otro extremo: dos
  /// líneas que salen del mismo archivo no se cruzan al salir.
  static List<ImpactEdgeCurve> _curvesOf(
    List<ImpactEdge> edges,
    List<ImpactNodeBox> boxes,
  ) {
    final rectById = {for (final box in boxes) box.node.id: box.rect};
    final drawable = edges
        .where(
          (edge) =>
              rectById.containsKey(edge.from) && rectById.containsKey(edge.to),
        )
        .toList();

    double centerOf(String id) => rectById[id]?.center.dy ?? 0;

    final outgoing = <String, List<ImpactEdge>>{};
    final incoming = <String, List<ImpactEdge>>{};
    for (final edge in drawable) {
      outgoing.putIfAbsent(edge.from, () => []).add(edge);
      incoming.putIfAbsent(edge.to, () => []).add(edge);
    }
    for (final list in outgoing.values) {
      list.sort((a, b) => centerOf(a.to).compareTo(centerOf(b.to)));
    }
    for (final list in incoming.values) {
      list.sort((a, b) => centerOf(a.from).compareTo(centerOf(b.from)));
    }

    double portY(Rect rect, List<ImpactEdge> siblings, ImpactEdge edge) =>
        rect.top +
        rect.height * (siblings.indexOf(edge) + 1) / (siblings.length + 1);

    return [
      for (final edge in drawable)
        if ((rectById[edge.from], rectById[edge.to]) case (
          final Rect from,
          final Rect to,
        ))
          _curve(
            Offset(from.right, portY(from, outgoing[edge.from] ?? [], edge)),
            Offset(to.left, portY(to, incoming[edge.to] ?? [], edge)),
            edge.failing,
          ),
    ];
  }

  static ImpactEdgeCurve _curve(Offset start, Offset end, bool failing) {
    final middleX = (start.dx + end.dx) / 2;
    return (
      start: start,
      control1: Offset(middleX, start.dy),
      control2: Offset(middleX, end.dy),
      end: end,
      failing: failing,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImpactGraphLayout &&
          height == other.height &&
          boxes.length == other.boxes.length &&
          curves.length == other.curves.length &&
          Iterable.generate(
            boxes.length,
          ).every((index) => boxes[index] == other.boxes[index]) &&
          Iterable.generate(
            curves.length,
          ).every((index) => curves[index] == other.curves[index]);

  @override
  int get hashCode =>
      Object.hash(height, Object.hashAll(boxes), Object.hashAll(curves));
}
