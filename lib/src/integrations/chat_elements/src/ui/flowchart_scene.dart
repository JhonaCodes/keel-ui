import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_edges_painter.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un flowchart a tamaño natural: los grupos al fondo, las aristas
/// pintadas encima, y los textos de arista y los nodos como widgets arriba
/// de todo, en las posiciones que da [FlowchartLayout]. Quien lo muestra lo
/// escala; acá no se decide nada.
///
/// El texto no escala con la preferencia del sistema: la geometría lo midió
/// a su tamaño, y el diagrama entero se achica o se agranda junto.
class FlowchartScene extends StatelessWidget {
  const FlowchartScene({super.key, required this.layout});

  final FlowchartLayout layout;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: SizedBox.fromSize(
      size: layout.size,
      child: Stack(
        children: [
          ...layout.groups.map(
            (box) => Positioned.fromRect(
              rect: box.rect,
              child: _GroupFrame(title: box.group.title),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: FlowchartEdgesPainter(routes: layout.routes),
            ),
          ),
          ...layout.labels.map(
            (box) => Positioned.fromRect(
              rect: box.rect,
              child: _EdgeLabelPill(box: box),
            ),
          ),
          ...layout.nodes.map(
            (box) => Positioned.fromRect(
              rect: box.rect,
              child: _NodeTile(box: box),
            ),
          ),
        ],
      ),
    ),
  );
}

/// La caja de un `subgraph`, con su título arriba a la izquierda.
class _GroupFrame extends StatelessWidget {
  const _GroupFrame({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: FlowchartTones.groupFill,
      shape: 8.smoothBorder(
        side: const BorderSide(color: FlowchartTones.groupEdge),
      ),
    ),
    child: Align(
      alignment: .topLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          FlowchartLayout.groupPadding,
          4,
          FlowchartLayout.groupPadding,
          0,
        ),
        child: Text(
          title,
          maxLines: 1,
          overflow: .ellipsis,
          style: FlowchartTextRole.groupTitle.style,
        ),
      ),
    ),
  );
}

/// El texto de una arista, en una pastilla sobre la línea.
class _EdgeLabelPill extends StatelessWidget {
  const _EdgeLabelPill({required this.box});

  final FlowchartLabelBox box;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: FlowchartTones.labelFill,
      shape: box.radius.smoothBorder(
        side: const BorderSide(color: FlowchartTones.labelEdge),
      ),
    ),
    child: Center(
      child: Text(
        box.text,
        textAlign: .center,
        softWrap: false,
        style: FlowchartTextRole.edgeLabel.style,
      ),
    ),
  );
}

/// Un nodo: la caja redondeada con su texto centrado. Una decisión lleva
/// borde latón y un ◆ chico; una subrutina, sus dos líneas a los costados.
class _NodeTile extends StatelessWidget {
  const _NodeTile({required this.box});

  final FlowchartNodeBox box;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: box.tooltip,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: box.fill,
        shape: box.radius.smoothBorder(side: BorderSide(color: box.stroke)),
      ),
      child: Stack(
        children: [
          if (box.isSubroutine) _SubroutineRules(color: box.stroke),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: FlowchartLayout.nodePaddingX,
              ),
              child: Row(
                mainAxisAlignment: .center,
                spacing: FlowchartLayout.decisionMarkGap,
                children: [
                  if (box.isDecision) const _DecisionMark(),
                  _NodeLines(lines: box.lines, role: box.textRole),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _NodeLines extends StatelessWidget {
  const _NodeLines({required this.lines, required this.role});

  final List<String> lines;
  final FlowchartTextRole role;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      ...lines.map(
        (line) => Text(
          line,
          maxLines: 1,
          softWrap: false,
          overflow: .clip,
          textAlign: .center,
          style: role.style,
        ),
      ),
    ],
  );
}

/// El ◆ de una decisión: un cuadradito latón girado.
class _DecisionMark extends StatelessWidget {
  const _DecisionMark();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: FlowchartLayout.decisionMarkWidth,
    child: Center(
      child: Transform.rotate(
        angle: math.pi / 4,
        child: const SizedBox.square(
          dimension: 6,
          child: ColoredBox(color: FlowchartTones.decisionMark),
        ),
      ),
    ),
  );
}

/// Las dos líneas verticales de `A[[subrutina]]`.
class _SubroutineRules extends StatelessWidget {
  const _SubroutineRules({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.symmetric(vertical: BorderSide(color: color)),
        ),
      ),
    ),
  );
}
