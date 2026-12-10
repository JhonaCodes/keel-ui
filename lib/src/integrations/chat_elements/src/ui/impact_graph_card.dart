import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/impact_graph_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/impact_edges_painter.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// «◈ Dónde impacta»: del archivo cambiado a quien lo usa y a los tests, en
/// tres columnas. Verde lo cambiado y lo que pasa, rojo lo que falla, neutro
/// lo que solo lo usa; la arista roja punteada es por dónde llega la falla.
class ImpactGraphCard extends StatelessWidget {
  const ImpactGraphCard({super.key, required this.graph});

  final ImpactGraph graph;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ThreadReportCard(
      icon: Icons.hub_outlined,
      title: t.threadImpactTitle,
      details: [ReportHeaderText(t.threadImpactSubtitle)],
      note: t.threadImpactSource,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: _ImpactCanvas(graph: graph),
          ),
          const _ImpactLegend(),
        ],
      ),
    );
  }
}

/// El lienzo: las aristas pintadas abajo y los nodos como widgets encima, en
/// las posiciones que da [ImpactGraphLayout] para el ancho que hay.
class _ImpactCanvas extends StatelessWidget {
  const _ImpactCanvas({required this.graph});

  final ImpactGraph graph;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final layout = ImpactGraphLayout.of(graph, constraints.maxWidth);
      return SizedBox(
        height: layout.height,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: ImpactEdgesPainter(curves: layout.curves),
                ),
              ),
            ),
            ...layout.boxes.map(
              (box) => Positioned.fromRect(
                rect: box.rect,
                child: _ImpactNodeTile(node: box.node),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ImpactNodeTile extends StatelessWidget {
  const _ImpactNodeTile({required this.node});

  final ImpactNode node;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    alignment: .centerLeft,
    decoration: ShapeDecoration(
      color: node.fill,
      shape: 7.smoothBorder(side: BorderSide(color: node.stroke)),
    ),
    child: node.isTest ? _TestNodeLine(node: node) : _FileNodeLines(node: node),
  );
}

/// Un archivo: su nombre y, debajo, «cambiado · +49 −1» o qué hace con él.
class _FileNodeLines extends StatelessWidget {
  const _FileNodeLines({required this.node});

  final ImpactNode node;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final detail = node.toDetailLine(t);
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        _NodeText(text: node.toLabel(t), color: node.labelInk),
        if (detail.isNotEmpty) _NodeText(text: detail, color: node.detailInk),
      ],
    );
  }
}

/// Una corrida de tests: «✓ order_form.test · 1627» en una sola línea.
class _TestNodeLine extends StatelessWidget {
  const _TestNodeLine({required this.node});

  final ImpactNode node;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 5,
    children: [
      Icon(node.testIcon, size: 12, color: node.labelInk),
      Expanded(
        child: _NodeText(
          text: node.toTestLine(AppLocalizations.of(context)),
          color: node.labelInk,
        ),
      ),
    ],
  );
}

class _NodeText extends StatelessWidget {
  const _NodeText({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: .ellipsis,
    style: TextStyle(fontSize: 11, height: 1.3, color: color),
  );
}

/// Qué es cada color, y que la línea roja es por dónde llega la falla.
class _ImpactLegend extends StatelessWidget {
  const _ImpactLegend();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          _LegendEntry(
            color: AppColors.added,
            label: t.threadImpactLegendChanged,
          ),
          _LegendEntry(
            color: AppColors.removed,
            label: t.threadImpactLegendFails,
          ),
          _LegendEntry(
            color: ThreadTones.neutralEdge,
            label: t.threadImpactLegendUses,
          ),
          _LegendNote(text: t.threadImpactLegendFailPath),
        ],
      ),
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: .min,
    spacing: 5,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: ShapeDecoration(color: color, shape: 2.smoothBorder()),
      ),
      _LegendNote(text: label),
    ],
  );
}

class _LegendNote extends StatelessWidget {
  const _LegendNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
  );
}
