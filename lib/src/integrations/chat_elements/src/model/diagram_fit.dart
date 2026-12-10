import 'dart:math' as math;
import 'dart:ui';

/// Cómo entra un diagrama de tamaño natural en el ancho que hay.
///
/// En el hilo nunca hay que desplazarse de costado para verlo: se achica
/// hasta entrar a lo ancho (nunca se agranda), y si así queda muy alto se
/// achica un poco más, hasta [minReadableScale], para que se vea más
/// entero sin volverse ilegible. Lo que pasa de [maxHeight] se corta, y el
/// diagrama completo se abre aparte.
///
/// Transitorio: se calcula al dibujar, por eso no lleva JSON.
class DiagramFit {
  const DiagramFit({
    required this.scale,
    required this.size,
    required this.visibleHeight,
  });

  /// Dentro de una tarjeta del hilo.
  factory DiagramFit.inCard(Size natural, double maxWidth) {
    if (natural.isEmpty) return DiagramFit.natural(natural);
    final byWidth = maxWidth.isFinite ? maxWidth / natural.width : 1.0;
    final byHeight = maxHeight / natural.height;
    final scale = [
      1.0,
      byWidth,
      math.max(byHeight, minReadableScale),
    ].reduce(math.min);
    final size = natural * scale;
    return DiagramFit(
      scale: scale,
      size: size,
      visibleHeight: math.min(size.height, maxHeight),
    );
  }

  /// En el panel ampliado: llena el ancho, hasta [maxPanelScale] si el
  /// diagrama es chico, y se recorre a lo alto.
  factory DiagramFit.inPanel(Size natural, double maxWidth) {
    if (natural.isEmpty || !maxWidth.isFinite) {
      return DiagramFit.natural(natural);
    }
    final scale = (maxWidth / natural.width).clamp(
      minPanelScale,
      maxPanelScale,
    );
    final size = natural * scale;
    return DiagramFit(scale: scale, size: size, visibleHeight: size.height);
  }

  /// Tal como es.
  DiagramFit.natural(Size natural)
    : this(scale: 1, size: natural, visibleHeight: natural.height);

  /// Lo más alto que se muestra un diagrama dentro del hilo.
  static const maxHeight = 360.0;
  static const minReadableScale = 0.85;
  static const minPanelScale = 0.25;
  static const maxPanelScale = 1.6;

  final double scale;

  /// El tamaño ya escalado.
  final Size size;

  /// Lo que se ve de alto: el escalado, o [maxHeight] si se corta.
  final double visibleHeight;

  bool get isClipped => visibleHeight < size.height - 0.5;

  /// El ancho del lienzo del panel ampliado: el de la vista, o más si el
  /// diagrama no entra ni a la escala mínima.
  double canvasWidth(double viewportWidth, double padding) =>
      math.max(viewportWidth, size.width + padding * 2);

  DiagramFit copyWith({double? scale, Size? size, double? visibleHeight}) =>
      DiagramFit(
        scale: scale ?? this.scale,
        size: size ?? this.size,
        visibleHeight: visibleHeight ?? this.visibleHeight,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagramFit &&
          scale == other.scale &&
          size == other.size &&
          visibleHeight == other.visibleHeight;

  @override
  int get hashCode => Object.hash(scale, size, visibleHeight);
}
