import 'package:flutter/material.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/flowchart_scene_cache.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_graph.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/diagram_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_scene.dart';

/// Un flowchart de mermaid dibujado acá, con la letra y los colores de la
/// app, en vez de una imagen ajena: cajas redondeadas con borde fino,
/// aristas curvas con puntas chicas, el texto de cada arista en una
/// pastilla. Entra siempre a lo ancho del hilo (ver [DiagramCard]).
///
/// La geometría se pide una vez al montarse, fuera de `build()`, y queda
/// recordada por grafo ([FlowchartSceneCache]): volver a pasar por el
/// mensaje la encuentra hecha.
class FlowchartView extends StatefulWidget {
  const FlowchartView({
    super.key,
    required this.graph,
    this.title = '',
    this.source = '',
  });

  final FlowchartGraph graph;

  /// El título de la tarjeta; vacío para «Diagrama».
  final String title;

  /// El código mermaid, para copiarlo.
  final String source;

  @override
  State<FlowchartView> createState() => _FlowchartViewState();
}

class _FlowchartViewState extends State<FlowchartView> {
  late FlowchartLayout _layout = _layoutOf(widget.graph);

  static FlowchartLayout _layoutOf(FlowchartGraph graph) =>
      FlowchartSceneService.cache.notifier.layoutOf(graph);

  @override
  void didUpdateWidget(FlowchartView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.graph != widget.graph) _layout = _layoutOf(widget.graph);
  }

  @override
  Widget build(BuildContext context) => DiagramCard(
    title: widget.title,
    source: widget.source,
    natural: _layout.size,
    child: FlowchartScene(layout: _layout),
  );
}
