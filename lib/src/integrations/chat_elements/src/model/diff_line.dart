/// Qué le pasó a una línea entre el antes y el después de un archivo.
enum DiffLineKind { same, added, removed }

/// Una línea del archivo completo tal como se lee en el diff: el texto, qué le
/// pasó y su número en el archivo viejo y en el nuevo (una línea sumada no
/// tiene número viejo; una quitada no tiene número nuevo).
///
/// Derivada de un [ThreadFileChange] en cada lectura: no se edita ni se
/// guarda, por eso no lleva `copyWith` ni JSON.
class DiffLine {
  const DiffLine({
    required this.kind,
    required this.text,
    this.oldNumber,
    this.newNumber,
  });

  final DiffLineKind kind;
  final String text;
  final int? oldNumber;
  final int? newNumber;

  /// El número que va en el canal: el nuevo, o el viejo si la línea se quitó.
  int get displayNumber => newNumber ?? oldNumber ?? 0;

  bool get isChange => kind != DiffLineKind.same;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiffLine &&
          kind == other.kind &&
          text == other.text &&
          oldNumber == other.oldNumber &&
          newNumber == other.newNumber;

  @override
  int get hashCode => Object.hash(kind, text, oldNumber, newNumber);
}
