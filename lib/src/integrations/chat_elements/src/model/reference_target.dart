/// Un lugar del repo al que lleva una referencia: el archivo (ruta absoluta
/// y relativa a la carpeta de trabajo) y, si se sabe, la línea o el rango.
///
/// Transitorio: lo arma la resolución y no se serializa.
class ReferenceTarget {
  const ReferenceTarget({
    required this.path,
    required this.relativePath,
    this.line,
    this.lineEnd,
  });

  final String path;
  final String relativePath;
  final int? line;
  final int? lineEnd;

  ReferenceTarget copyWith({
    String? path,
    String? relativePath,
    int? line,
    int? lineEnd,
  }) => ReferenceTarget(
    path: path ?? this.path,
    relativePath: relativePath ?? this.relativePath,
    line: line ?? this.line,
    lineEnd: lineEnd ?? this.lineEnd,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceTarget &&
          path == other.path &&
          relativePath == other.relativePath &&
          line == other.line &&
          lineEnd == other.lineEnd;

  @override
  int get hashCode => Object.hash(path, relativePath, line, lineEnd);
}
