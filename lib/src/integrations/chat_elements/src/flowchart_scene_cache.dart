import 'package:flutter/painting.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_graph.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/mermaid_diagram_source.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_presentation.dart';

/// Los diagramas ya leídos y acomodados en esta corrida de la app.
///
/// Leer el código y acomodar el grafo no pasa en `build()`: el widget lo
/// pide una vez al montarse, y un mensaje que sale de la vista y vuelve —la
/// lista del hilo construye a demanda— lo encuentra hecho, en el primer
/// frame y a su alto final. El hilo no salta.
///
/// Las dos cosas se recuerdan por separado: el código leído, por el texto
/// del bloque; la geometría, por el grafo (dos bloques que solo difieren en
/// un comentario comparten el dibujo).
class FlowchartSceneCache {
  static const _capacity = 64;

  final _sources = <String, MermaidDiagramSource>{};
  final _layouts = <FlowchartGraph, FlowchartLayout>{};
  final _painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);

  /// El bloque ```mermaid leído: título, código y, si se puede dibujar acá,
  /// el flowchart.
  MermaidDiagramSource sourceOf(String code) =>
      _recall(_sources, code, () => MermaidDiagramSource.parse(code));

  /// La geometría de [graph] a tamaño natural.
  FlowchartLayout layoutOf(FlowchartGraph graph) =>
      _recall(_layouts, graph, () => FlowchartLayout.of(graph, _widthOf));

  double _widthOf(String text, FlowchartTextRole role) {
    _painter
      ..text = TextSpan(text: text, style: role.style)
      ..layout();
    return _painter.width;
  }

  /// Lo ya calculado, o lo calcula y lo guarda. En orden de uso: el
  /// primero es el que hace más que no se pide, y sale al pasar del tope.
  static V _recall<K, V>(Map<K, V> memory, K key, V Function() compute) {
    final known = memory.remove(key);
    final value = known ?? compute();
    memory[key] = value;
    if (memory.length > _capacity) memory.remove(memory.keys.first);
    return value;
  }
}

/// Un solo caché de diagramas para toda la app, del lado de la UI.
mixin FlowchartSceneService {
  static final ReactiveNotifier<FlowchartSceneCache> cache =
      ReactiveNotifier<FlowchartSceneCache>(FlowchartSceneCache.new);
}
