import 'dart:convert';

import 'package:flutter/painting.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';

/// El pedido a mermaid.ink de un diagrama que no se dibuja acá (secuencia,
/// clases, estados, gantt, torta…): con el tema oscuro de Keel, en vez del
/// tema por defecto de mermaid sobre fondo claro.
///
/// mermaid.ink acepta, en lugar del código pelado, el estado del editor de
/// mermaid: `{"code": …, "mermaid": {configuración}}`. Así viajan los
/// colores sin tocar el código del diagrama.
extension MermaidInkPayload on String {
  String toMermaidInkPayload() => jsonEncode({
    'code': this,
    'mermaid': {'theme': 'dark', 'themeVariables': MermaidInkTheme.variables},
  });
}

/// Los colores de la app traducidos a las variables de tema de mermaid.
abstract final class MermaidInkTheme {
  static final variables = Map<String, String>.unmodifiable({
    'darkMode': 'true',
    'background': AppColors.panel.toCssHex(),
    'fontFamily': 'JetBrains Mono, ui-monospace, monospace',
    'fontSize': '13px',
    'primaryColor': AppColors.raise.toCssHex(),
    'primaryTextColor': AppColors.ink.toCssHex(),
    'primaryBorderColor': AppColors.inkFaint.toCssHex(),
    'secondaryColor': AppColors.raise.toCssHex(),
    'tertiaryColor': AppColors.panel.toCssHex(),
    'mainBkg': AppColors.raise.toCssHex(),
    'nodeBorder': AppColors.inkFaint.toCssHex(),
    'lineColor': AppColors.inkFaint.toCssHex(),
    'textColor': AppColors.ink.toCssHex(),
    'titleColor': AppColors.ink.toCssHex(),
    'edgeLabelBackground': AppColors.panel.toCssHex(),
    'clusterBkg': AppColors.bg.toCssHex(),
    'clusterBorder': AppColors.rule.toCssHex(),
    'actorBkg': AppColors.raise.toCssHex(),
    'actorBorder': AppColors.inkFaint.toCssHex(),
    'actorTextColor': AppColors.ink.toCssHex(),
    'actorLineColor': AppColors.inkFaint.toCssHex(),
    'signalColor': AppColors.inkSoft.toCssHex(),
    'signalTextColor': AppColors.ink.toCssHex(),
    'labelBoxBkgColor': AppColors.raise.toCssHex(),
    'labelBoxBorderColor': AppColors.inkFaint.toCssHex(),
    'labelTextColor': AppColors.ink.toCssHex(),
    'loopTextColor': AppColors.inkSoft.toCssHex(),
    'noteBkgColor': AppColors.brassDeep.toCssHex(),
    'noteBorderColor': AppColors.brass.toCssHex(),
    'noteTextColor': AppColors.ink.toCssHex(),
    'activationBkgColor': AppColors.rule.toCssHex(),
    'activationBorderColor': AppColors.inkFaint.toCssHex(),
    'sequenceNumberColor': AppColors.onBrass.toCssHex(),
    'stateBkg': AppColors.raise.toCssHex(),
    'stateLabelColor': AppColors.ink.toCssHex(),
    'transitionColor': AppColors.inkFaint.toCssHex(),
    'transitionLabelColor': AppColors.inkSoft.toCssHex(),
    'classText': AppColors.ink.toCssHex(),
    'sectionBkgColor': AppColors.raise.toCssHex(),
    'altSectionBkgColor': AppColors.panel.toCssHex(),
    'taskBkgColor': AppColors.brassDeep.toCssHex(),
    'taskBorderColor': AppColors.brass.toCssHex(),
    'taskTextColor': AppColors.ink.toCssHex(),
    'doneTaskBkgColor': AppColors.added.toCssHex(),
    'critBkgColor': AppColors.removed.toCssHex(),
    'gridColor': AppColors.rule.toCssHex(),
    'todayLineColor': AppColors.brass.toCssHex(),
    'pieTitleTextColor': AppColors.ink.toCssHex(),
    'pieSectionTextColor': AppColors.ink.toCssHex(),
    'pieStrokeColor': AppColors.panel.toCssHex(),
    'pieOuterStrokeColor': AppColors.rule.toCssHex(),
    for (final (index, color) in kProjectMemberPalette.indexed)
      'pie${index + 1}': color.toCssHex(),
  });
}

/// El color como lo piden mermaid.ink y mermaid: sin alfa.
extension MermaidInkColor on Color {
  /// `rrggbb`, para el parámetro `bgColor` de la URL.
  String toRgbHex() =>
      toARGB32().toRadixString(16).padLeft(8, '0').substring(2);

  /// `#rrggbb`, para las variables del tema.
  String toCssHex() => '#${toRgbHex()}';
}
