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
    this.keelAiAgentId,
    this.seenKeelAiReplies = 0,
    this.withContext = true,
    this.focusRequest = 0,
  });

  static const double minWidth = 320;
  static const double maxWidth = 560;
  static const double defaultWidth = 400;

  final DockPanel panel;
  final double width;

  /// La conversación de Keel AI que muestra la columna.
  final String? keelAiAgentId;

  /// Cuántas respuestas de Keel AI ya se vieron: lo que pase de acá es el
  /// número de la insignia de la barra cuando la columna muestra otra cosa.
  final int seenKeelAiReplies;

  /// Si el próximo mensaje a Keel AI lleva lo que tenés abierto.
  final bool withContext;

  /// Sube cada vez que algo pide el foco en el compositor de Keel AI (⌘L):
  /// la vista lo ve cambiar y enfoca. Es un número, no un FocusNode, para
  /// que el estado no cargue objetos de la UI.
  final int focusRequest;

  DockState copyWith({
    DockPanel? panel,
    double? width,
    String? keelAiAgentId,
    int? seenKeelAiReplies,
    bool? withContext,
    int? focusRequest,
  }) => DockState(
    panel: panel ?? this.panel,
    width: width ?? this.width,
    keelAiAgentId: keelAiAgentId ?? this.keelAiAgentId,
    seenKeelAiReplies: seenKeelAiReplies ?? this.seenKeelAiReplies,
    withContext: withContext ?? this.withContext,
    focusRequest: focusRequest ?? this.focusRequest,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DockState &&
          panel == other.panel &&
          width == other.width &&
          keelAiAgentId == other.keelAiAgentId &&
          seenKeelAiReplies == other.seenKeelAiReplies &&
          withContext == other.withContext &&
          focusRequest == other.focusRequest;

  @override
  int get hashCode => Object.hash(
    panel,
    width,
    keelAiAgentId,
    seenKeelAiReplies,
    withContext,
    focusRequest,
  );
}
