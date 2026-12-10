/// Un elemento de una carpeta nombrada en el texto: su nombre y si es otra
/// carpeta.
///
/// Transitorio: lo arma la resolución y no se serializa.
class ReferenceFolderEntry {
  const ReferenceFolderEntry({required this.name, this.isDirectory = false});

  final String name;
  final bool isDirectory;

  /// El nombre, con «/» al final si es una carpeta.
  String get displayName => isDirectory ? '$name/' : name;

  ReferenceFolderEntry copyWith({String? name, bool? isDirectory}) =>
      ReferenceFolderEntry(
        name: name ?? this.name,
        isDirectory: isDirectory ?? this.isDirectory,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceFolderEntry &&
          name == other.name &&
          isDirectory == other.isDirectory;

  @override
  int get hashCode => Object.hash(name, isDirectory);
}
