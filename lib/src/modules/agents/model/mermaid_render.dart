import 'dart:typed_data';

/// Qué diagrama se pidió y con qué colores: dos pedidos iguales dan la misma
/// imagen.
typedef MermaidRenderKey = ({String code, bool dark, String backgroundHex});

/// Un diagrama ya dibujado: el PNG y su tamaño en píxeles. El tamaño viaja
/// con los bytes para que el widget reserve el alto exacto ANTES de pintar
/// la imagen. Vive en memoria mientras corre la app: no se edita ni se
/// guarda, por eso no lleva `copyWith` ni JSON.
class MermaidRender {
  const MermaidRender({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;

  double get aspectRatio => height == 0 ? 1 : width / height;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MermaidRender &&
          identical(bytes, other.bytes) &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(identityHashCode(bytes), width, height);
}
