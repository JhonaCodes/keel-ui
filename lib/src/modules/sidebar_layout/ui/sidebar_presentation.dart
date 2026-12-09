/// Las medidas del sidebar de proyectos, sacadas del CSS del mockup
/// aprobado (`docs/mockup/keel-ai-acoplado.html`). Tenerlas con nombre es lo
/// que permite que una fila de grupo, una de proyecto y una de sesión se
/// alineen sin que cada una invente su número.
abstract final class SidebarMetrics {
  static const width = 268.0;

  static const titleSize = 13.5;
  static const projectSize = 13.0;
  static const rowSize = 12.5;
  static const sectionSize = 12.0;
  static const smallSize = 11.5;
  static const tinySize = 11.0;
  static const glyphSize = 10.0;

  static const rowRadius = 6.0;
  static const fieldRadius = 7.0;
  static const tabRadius = 5.0;
  static const keyRadius = 4.0;

  static const iconButton = 28.0;
  static const iconSize = 15.0;

  static const swatch = 8.0;
  static const swatchRadius = 2.0;
  static const guideWidth = 2.0;

  /// Qué tan fuerte se ve el color del grupo en su guía lateral.
  static const guideAlpha = 0.55;

  static const pulse = 6.0;
  static const pulseRing = 6.0;

  static const miniWidth = 24.0;
  static const miniHeight = 3.0;
  static const miniRadius = 2.0;

  static const spinner = 9.0;
  static const spinnerStroke = 2.0;

  /// La sangría de las filas que cuelgan del proyecto abierto.
  static const sessionIndent = 24.0;
  static const tabsIndent = 22.0;
}

/// Los signos tipográficos del sidebar. No son palabras —no se traducen—,
/// pero tienen nombre para no repetirlos sueltos.
abstract final class SidebarGlyphs {
  static const separator = ' · ';
  static const channel = '#';
  static const chevronOpen = '▾';
  static const chevronClosed = '›';
}
