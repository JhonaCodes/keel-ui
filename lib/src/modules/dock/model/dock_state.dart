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
    this.keelAiAgentId,
    this.seenKeelAiReplies = 0,
    this.focusRequest = 0,
  });

  static const double minWidth = 320;
  static const double maxWidth = 560;
  static const double defaultWidth = 400;

  final DockPanel panel;
  final double width;
  final double automodeWidth;
  static const automodeMinWidth = 560.0;
  static const automodeMaxWidth = 800.0;

  // Reserve 44 for the toolbar and 496 for the other columns at 1100.
  double panelWidth(double windowWidth) => panel == DockPanel.automode
      ? automodeWidth.clamp(
          automodeMinWidth,
          (windowWidth - 540).clamp(automodeMinWidth, automodeMaxWidth),
        )
      : width;

  DockState dragged(double dx, double windowWidth) {
    if (panel != DockPanel.automode) {
      return copyWith(width: (width - dx).clamp(minWidth, maxWidth));
    }
    final next = copyWith(automodeWidth: panelWidth(windowWidth) - dx);
    return copyWith(automodeWidth: next.panelWidth(windowWidth));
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
    String? keelAiAgentId,
    int? seenKeelAiReplies,
    int? focusRequest,
  }) => DockState(
    panel: panel ?? this.panel,
    width: width ?? this.width,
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
          automodeWidth == other.automodeWidth &&
          keelAiAgentId == other.keelAiAgentId &&
          seenKeelAiReplies == other.seenKeelAiReplies &&
          focusRequest == other.focusRequest;

  @override
  int get hashCode => Object.hash(
    panel,
    width,
    automodeWidth,
    keelAiAgentId,
    seenKeelAiReplies,
    focusRequest,
  );
}
