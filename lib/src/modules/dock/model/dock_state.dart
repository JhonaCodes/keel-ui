import 'package:flutter/foundation.dart';

/// Qué muestra la columna derecha de la ventana.
enum DockPanel {
  /// El chat de Keel AI.
  keelAi,

  /// El estado del flujo de la sesión abierta.
  flow,

  /// Los tickets de Linear y GitHub que escucha el automode.
  automode,

  /// Las aprobaciones que esperan en todas las máquinas.
  keel,

  /// Columna cerrada: la sesión toma todo el ancho.
  none,
}

/// El estado de la columna derecha. Transitorio: vive mientras la app está
/// abierta y no se serializa.
@immutable
class DockState {
  const DockState({
    this.panel = DockPanel.keelAi,
    this.width = DockState.defaultWidth,
    this.automodeWidth = 640,
    this.keelAiWidth = keelAiMinWidth,
    this.keelAiAgentId,
    this.seenKeelAiReplies = 0,
    this.focusRequest = 0,
  });

  static const double minWidth = 320;
  static const double maxWidth = 560;
  static const double defaultWidth = 400;

  final DockPanel panel;
  final double width;
  final double keelAiWidth;
  static const keelAiMinWidth = 600.0;
  static const keelAiMaxWidth = 750.0;
  final double automodeWidth;
  static const automodeMinWidth = 560.0;
  static const automodeMaxWidth = 800.0;

  // Reserve 44 for the toolbar and 496 for the other columns.
  double _bounded(double value, double windowWidth) {
    final (min, max) = panel == DockPanel.keelAi
        ? (keelAiMinWidth, keelAiMaxWidth)
        : (automodeMinWidth, automodeMaxWidth);
    return value.clamp(min, (windowWidth - 540).clamp(min, max));
  }

  double panelWidth(double windowWidth) => switch (panel) {
    DockPanel.keelAi => _bounded(keelAiWidth, windowWidth),
    DockPanel.automode => _bounded(automodeWidth, windowWidth),
    _ => width,
  };

  DockState dragged(double dx, double windowWidth) {
    final next = panelWidth(windowWidth) - dx;
    return switch (panel) {
      DockPanel.keelAi => copyWith(keelAiWidth: _bounded(next, windowWidth)),
      DockPanel.automode => copyWith(
        automodeWidth: _bounded(next, windowWidth),
      ),
      _ => copyWith(width: next.clamp(minWidth, maxWidth)),
    };
  }

  /// La conversación de Keel AI que muestra la columna.
  final String? keelAiAgentId;

  /// Cuántas respuestas de Keel AI ya se vieron: lo que pase de acá es el
  /// número de la insignia de la barra cuando la columna muestra otra cosa.
  final int seenKeelAiReplies;

  /// Sube cada vez que algo pide el foco en el compositor de Keel AI (⌘L):
  /// la vista lo ve cambiar y enfoca. Es un número, no un FocusNode, para
  /// que el estado no cargue objetos de la UI.
  final int focusRequest;

  DockState copyWith({
    DockPanel? panel,
    double? width,
    double? automodeWidth,
    double? keelAiWidth,
    String? keelAiAgentId,
    int? seenKeelAiReplies,
    int? focusRequest,
  }) => DockState(
    panel: panel ?? this.panel,
    width: width ?? this.width,
    keelAiWidth: keelAiWidth ?? this.keelAiWidth,
    automodeWidth: automodeWidth ?? this.automodeWidth,
    keelAiAgentId: keelAiAgentId ?? this.keelAiAgentId,
    seenKeelAiReplies: seenKeelAiReplies ?? this.seenKeelAiReplies,
    focusRequest: focusRequest ?? this.focusRequest,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DockState &&
          panel == other.panel &&
          width == other.width &&
          keelAiWidth == other.keelAiWidth &&
          automodeWidth == other.automodeWidth &&
          keelAiAgentId == other.keelAiAgentId &&
          seenKeelAiReplies == other.seenKeelAiReplies &&
          focusRequest == other.focusRequest;

  @override
  int get hashCode => Object.hash(
    panel,
    width,
    automodeWidth,
    keelAiWidth,
    keelAiAgentId,
    seenKeelAiReplies,
    focusRequest,
  );
}
