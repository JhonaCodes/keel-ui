import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_edge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_layout.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_node.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// Los tonos de un diagrama: los mismos del grafo «Dónde impacta». Cajas
/// apenas levantadas con borde de 1 px, aristas finas en gris, y el latón
/// solo para las decisiones.
abstract final class FlowchartTones {
  static const nodeFill = AppColors.raise;
  static final nodeEdge = AppColors.inkFaint.withValues(alpha: 0.45);
  static const terminalEdge = AppColors.inkFaint;

  /// Opaco a propósito: una caja translúcida deja ver las aristas de abajo.
  static final decisionFill = Color.alphaBlend(
    AppColors.brass.withValues(alpha: 0.08),
    AppColors.raise,
  );
  static final decisionEdge = AppColors.brass.withValues(alpha: 0.75);
  static const decisionMark = AppColors.brass;
  static final edge = ThreadTones.graphEdge;
  static const thickEdge = AppColors.inkSoft;
  static const labelFill = AppColors.panel;
  static const labelEdge = AppColors.rule;
  static final groupFill = AppColors.bg.withValues(alpha: 0.7);
  static const groupEdge = AppColors.rule;
  static const canvas = AppColors.panel;

  /// El velo que tapa el final de un diagrama cortado.
  static final fadeStart = AppColors.panel.withValues(alpha: 0);
  static const fadeEnd = AppColors.panel;
}

/// La letra de cada texto del diagrama. La geometría mide con esta misma
/// letra, así que la caja siempre le queda justa al texto. El espaciado va
/// en cero a propósito: si no, se hereda el del tema de Material y el texto
/// dibujado sale más ancho que el medido.
extension FlowchartTextRoleStyle on FlowchartTextRole {
  TextStyle get style => switch (this) {
    FlowchartTextRole.node => const TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: FlowchartLayout.nodeFontSize,
      height: FlowchartLayout.lineHeight,
      letterSpacing: 0,
      color: AppColors.ink,
    ),
    FlowchartTextRole.terminalNode => const TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: FlowchartLayout.nodeFontSize,
      height: FlowchartLayout.lineHeight,
      letterSpacing: 0,
      fontWeight: .w600,
      color: AppColors.ink,
    ),
    FlowchartTextRole.edgeLabel => const TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: FlowchartLayout.labelFontSize,
      height: FlowchartLayout.lineHeight,
      letterSpacing: 0,
      color: AppColors.inkSoft,
    ),
    FlowchartTextRole.groupTitle => const TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: FlowchartLayout.groupFontSize,
      height: FlowchartLayout.lineHeight,
      letterSpacing: 0,
      fontWeight: .w500,
      color: AppColors.inkSoft,
    ),
  };
}

/// Cómo se pinta cada nodo según su forma. No se copian las formas de
/// mermaid: todas son la misma caja redondeada, con el radio y el borde
/// como única diferencia.
extension FlowchartNodeBoxPresentation on FlowchartNodeBox {
  bool get isDecision => node.shape == FlowchartNodeShape.decision;

  bool get isSubroutine => node.shape == FlowchartNodeShape.subroutine;

  Color get fill =>
      isDecision ? FlowchartTones.decisionFill : FlowchartTones.nodeFill;

  Color get stroke => switch (node.shape) {
    FlowchartNodeShape.decision => FlowchartTones.decisionEdge,
    _ when isTerminal => FlowchartTones.terminalEdge,
    _ => FlowchartTones.nodeEdge,
  };

  double get radius => switch (node.shape) {
    FlowchartNodeShape.box ||
    FlowchartNodeShape.subroutine ||
    FlowchartNodeShape.flag => 5,
    FlowchartNodeShape.rounded || FlowchartNodeShape.decision => 9,
    FlowchartNodeShape.stadium ||
    FlowchartNodeShape.circle => rect.shortestSide / 2,
  };

  FlowchartTextRole get textRole =>
      isTerminal ? FlowchartTextRole.terminalNode : FlowchartTextRole.node;

  /// El texto entero cuando no entró en la caja; vacío si entró.
  String get tooltip => isTruncated ? node.label : '';
}

/// La pastilla de una arista: redonda si es de una línea, de esquinas
/// suaves si son dos.
extension FlowchartLabelBoxPresentation on FlowchartLabelBox {
  double get radius => lines.length > 1 ? AppRadius.control : AppRadius.pill;

  String get text => lines.join('\n');
}

/// El trazo de cada tipo de arista.
extension FlowchartEdgeStrokePresentation on FlowchartEdgeStroke {
  Color get color => switch (this) {
    FlowchartEdgeStroke.thick => FlowchartTones.thickEdge,
    FlowchartEdgeStroke.solid ||
    FlowchartEdgeStroke.dotted ||
    FlowchartEdgeStroke.invisible => FlowchartTones.edge,
  };

  double get width => switch (this) {
    FlowchartEdgeStroke.thick => 1.8,
    FlowchartEdgeStroke.solid ||
    FlowchartEdgeStroke.dotted ||
    FlowchartEdgeStroke.invisible => 1,
  };

  bool get isDashed => this == FlowchartEdgeStroke.dotted;
}

/// El título de un diagrama: el que trae, o «Diagrama».
extension DiagramTitlePresentation on String {
  String toDiagramTitle(AppLocalizations t) =>
      isEmpty ? t.diagramDefaultTitle : this;
}
