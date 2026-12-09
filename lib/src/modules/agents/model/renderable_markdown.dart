/// El texto de un mensaje, listo para el lector de markdown.
extension RenderableMarkdown on String {
  /// Una cerca de código pegada al final de una frase («…ahora presente.
  /// ```keel-outcome») no se reconoce como bloque: el lector la deja como
  /// texto, con los ``` a la vista y el resto del mensaje roto. Acá pasa a su
  /// propia línea, con un párrafo antes.
  String toRenderableMarkdown() => replaceAllMapped(
    RegExp(r'([^\n])```([\w-]*\n)'),
    (match) => '${match[1]}\n\n```${match[2]}',
  );
}
