/// Qué nombra una referencia del texto de un agente.
enum CodeReferenceKind { file, folder, symbol }

/// Un `código` del texto de un agente que parece nombrar algo del repo: un
/// archivo (`form_context.dart:170`, `lib/src/x.dart:12-18`), una carpeta
/// (`lib/`) o un símbolo (`DeliveryOptionsState.relationshipAttrs`,
/// `OrderForm`, `submitOrder()`).
///
/// Que lo parezca no quiere decir que exista: eso lo dice la resolución
/// contra la carpeta de trabajo. Lo que no se encuentra queda como texto.
///
/// Transitorio: se lee del texto en cada dibujo y no se serializa.
class CodeReference {
  const CodeReference({
    required this.raw,
    required this.kind,
    this.path = '',
    this.line,
    this.lineEnd,
    this.owner = '',
    this.member = '',
  });

  /// El texto tal cual lo escribió el agente, sin las comillas invertidas.
  final String raw;
  final CodeReferenceKind kind;

  /// En un archivo o una carpeta, la ruta como vino (relativa o absoluta).
  final String path;

  /// La línea nombrada (`:170`), y el final de un rango (`:170-175`).
  final int? line;
  final int? lineEnd;

  /// En un símbolo: el tipo (`DeliveryOptionsState`, o el nombre entero si
  /// es una clase suelta) y el miembro (`relationshipAttrs`, o la función
  /// suelta de `submitOrder()`). El que no aplica va vacío.
  final String owner;
  final String member;

  /// Las extensiones que hacen de `nombre.ext` un archivo y no un
  /// `Tipo.miembro`.
  static const fileExtensions = {
    'dart',
    'ts',
    'tsx',
    'js',
    'jsx',
    'mjs',
    'cjs',
    'py',
    'rs',
    'go',
    'swift',
    'kt',
    'kts',
    'java',
    'rb',
    'php',
    'c',
    'h',
    'cc',
    'cpp',
    'hpp',
    'm',
    'mm',
    'cs',
    'md',
    'mdx',
    'yaml',
    'yml',
    'json',
    'toml',
    'lock',
    'gradle',
    'xml',
    'html',
    'css',
    'scss',
    'sh',
    'zsh',
    'bash',
    'sql',
    'proto',
    'arb',
    'txt',
    'env',
    'plist',
    'graphql',
    'vue',
    'svelte',
    'ini',
    'cfg',
    'conf',
    'sol',
    'lua',
    'ex',
    'exs',
    'erl',
  };

  static final _filePattern = RegExp(
    r'^((?:/|\./|~/)?(?:[\w.@+-]+/)*[\w@+-][\w.@+-]*\.([A-Za-z][A-Za-z0-9]{0,7}))'
    r'(?::(\d+)(?:-(\d+))?)?$',
  );
  static final _folderPattern = RegExp(r'^(?:/|\./|~/)?(?:[\w.@+-]+/)+$');
  static final _memberPattern = RegExp(
    r'^([A-Z][A-Za-z0-9_]*)\.([A-Za-z_][A-Za-z0-9_]*)(?:\(\))?$',
  );
  static final _typePattern = RegExp(r'^[A-Z][A-Za-z0-9_]*[a-z][A-Za-z0-9_]*$');
  static final _functionPattern = RegExp(r'^([a-z_][A-Za-z0-9_]*)\(\)$');

  /// Lo que nombra [code], o null si no parece una referencia.
  static CodeReference? tryParse(String code) {
    final raw = code.trim();
    if (raw.isEmpty || raw.contains(RegExp(r'\s'))) return null;
    if (_filePattern.firstMatch(raw) case final match?) {
      final path = match.group(1) ?? '';
      final extension = (match.group(2) ?? '').toLowerCase();
      if (path.contains('/') || fileExtensions.contains(extension)) {
        return CodeReference(
          raw: raw,
          kind: CodeReferenceKind.file,
          path: path,
          line: int.tryParse(match.group(3) ?? ''),
          lineEnd: int.tryParse(match.group(4) ?? ''),
        );
      }
    }
    if (_folderPattern.hasMatch(raw)) {
      return CodeReference(raw: raw, kind: CodeReferenceKind.folder, path: raw);
    }
    if (_memberPattern.firstMatch(raw) case final match?) {
      return CodeReference(
        raw: raw,
        kind: CodeReferenceKind.symbol,
        owner: match.group(1) ?? '',
        member: match.group(2) ?? '',
      );
    }
    if (_functionPattern.firstMatch(raw) case final match?) {
      return CodeReference(
        raw: raw,
        kind: CodeReferenceKind.symbol,
        member: match.group(1) ?? '',
      );
    }
    if (raw.length >= 3 && _typePattern.hasMatch(raw)) {
      return CodeReference(
        raw: raw,
        kind: CodeReferenceKind.symbol,
        owner: raw,
      );
    }
    return null;
  }

  CodeReference copyWith({
    String? raw,
    CodeReferenceKind? kind,
    String? path,
    int? line,
    int? lineEnd,
    String? owner,
    String? member,
  }) => CodeReference(
    raw: raw ?? this.raw,
    kind: kind ?? this.kind,
    path: path ?? this.path,
    line: line ?? this.line,
    lineEnd: lineEnd ?? this.lineEnd,
    owner: owner ?? this.owner,
    member: member ?? this.member,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CodeReference &&
          raw == other.raw &&
          kind == other.kind &&
          path == other.path &&
          line == other.line &&
          lineEnd == other.lineEnd &&
          owner == other.owner &&
          member == other.member;

  @override
  int get hashCode =>
      Object.hash(raw, kind, path, line, lineEnd, owner, member);
}
