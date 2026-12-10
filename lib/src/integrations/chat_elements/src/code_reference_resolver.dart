import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:path/path.dart' as p;

import 'package:keel_core/modules/agents/model/line_diff.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_folder_entry.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_content.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_resolution.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_target.dart';

/// Busca en el disco lo que nombran las referencias del texto de un agente
/// y lee el archivo de la que se abre. Todo fuera del hilo de la UI: recorrer
/// un repo y leer archivos no tiene por qué frenar el chat.
///
/// Cómo se resuelve:
///
/// - Una ruta, relativa a la carpeta de trabajo (o absoluta). Si no está
///   ahí, se busca en el repo un archivo cuya ruta termine igual; con
///   varias, la exacta primero y la lista para elegir.
/// - Una carpeta: un nivel de su contenido.
/// - Un símbolo: su definición, con una búsqueda de texto simple (`class X`,
///   `X(`, `get X`, `X =`, `def X`, `func X`…) en los archivos de código.
///
/// Buscar por nombre o por símbolo recorre el repo, así que solo se hace en
/// una carpeta que es un repo (tiene `.git`, `pubspec.yaml`,
/// `package.json`…): en la carpeta de inicio de un chat suelto, solo las
/// rutas.
class CodeReferenceResolver {
  const CodeReferenceResolver();

  static const _repoMarkers = [
    '.git',
    'pubspec.yaml',
    'package.json',
    'Cargo.toml',
    'go.mod',
    'pyproject.toml',
    'Package.swift',
    'build.gradle',
    'build.gradle.kts',
  ];

  static const _skippedDirectories = {
    'build',
    'node_modules',
    'Pods',
    'DerivedData',
    'target',
    'dist',
    'coverage',
    'vendor',
    'out',
    '__pycache__',
  };

  static const _sourceExtensions = {
    '.dart',
    '.ts',
    '.tsx',
    '.js',
    '.jsx',
    '.mjs',
    '.py',
    '.rs',
    '.go',
    '.swift',
    '.kt',
    '.kts',
    '.java',
    '.rb',
    '.php',
    '.c',
    '.h',
    '.cc',
    '.cpp',
    '.hpp',
    '.m',
    '.mm',
    '.cs',
    '.vue',
    '.svelte',
    '.lua',
    '.ex',
  };

  static const _maxIndexedFiles = 40000;
  static const _maxDepth = 14;
  static const _maxScannedBytes = 400 * 1024;
  static const _maxReadBytes = 2 * 1024 * 1024;
  static const _maxMatches = 8;

  /// Lo que nombra cada una de [references] dentro de [workingDirectory],
  /// por su texto. [indexedFiles] es la lista de archivos del repo ya
  /// recorrida, si se tiene; vuelve la que se usó, para no recorrerlo de
  /// nuevo en la próxima tanda.
  Future<({Map<String, ReferenceResolution> resolutions, List<String>? files})>
  resolve(
    String workingDirectory,
    List<CodeReference> references, {
    List<String>? indexedFiles,
  }) => _resolveInIsolate(workingDirectory, references, indexedFiles);

  /// Lee el archivo de [target] como está ahora y dice qué le hizo el
  /// cambio de la sesión a la línea nombrada, comparando con [before] (el
  /// archivo antes de la sesión). [hasChange] en falso: la sesión no tocó
  /// el archivo. Null si no se pudo leer o no es texto.
  Future<ReferencePeekContent?> load({
    required String path,
    required int? line,
    required int? lineEnd,
    required bool hasChange,
    required String? before,
  }) => _loadInIsolate(path, line, lineEnd, hasChange, before);

  static Future<
    ({Map<String, ReferenceResolution> resolutions, List<String>? files})
  >
  _resolveInIsolate(
    String workingDirectory,
    List<CodeReference> references,
    List<String>? indexedFiles,
  ) => Isolate.run(
    () => _resolveAll(workingDirectory, references, indexedFiles),
  );

  static Future<ReferencePeekContent?> _loadInIsolate(
    String path,
    int? line,
    int? lineEnd,
    bool hasChange,
    String? before,
  ) => Isolate.run(() => _read(path, line, lineEnd, hasChange, before));

  static ({Map<String, ReferenceResolution> resolutions, List<String>? files})
  _resolveAll(
    String workingDirectory,
    List<CodeReference> references,
    List<String>? indexedFiles,
  ) {
    final root = p.normalize(workingDirectory);
    final isRepo = _repoMarkers.any(
      (marker) =>
          FileSystemEntity.typeSync(p.join(root, marker)) !=
          FileSystemEntityType.notFound,
    );
    var files = indexedFiles;
    List<String> repoFiles() => files ??= isRepo ? _indexOf(root) : const [];

    final resolutions = <String, ReferenceResolution>{};
    final symbols = <CodeReference>[];
    for (final reference in references) {
      switch (reference.kind) {
        case CodeReferenceKind.folder:
          resolutions[reference.raw] = _folderOf(root, reference.path);
        case CodeReferenceKind.file:
          resolutions[reference.raw] = _fileOf(
            root,
            reference,
            isRepo ? repoFiles() : const [],
          );
        case CodeReferenceKind.symbol when isRepo:
          symbols.add(reference);
        case CodeReferenceKind.symbol:
          resolutions[reference.raw] = ReferenceResolution.notFound;
      }
    }
    if (symbols.isNotEmpty) {
      resolutions.addAll(_definitionsOf(root, symbols, repoFiles()));
    }
    return (resolutions: resolutions, files: files);
  }

  static String _absoluteOf(String root, String path) => switch (path) {
    _ when path.startsWith('~/') => p.join(
      Platform.environment['HOME'] ?? root,
      path.substring(2),
    ),
    _ when p.isAbsolute(path) => p.normalize(path),
    _ => p.normalize(p.join(root, path)),
  };

  static ReferenceResolution _folderOf(String root, String path) {
    final absolute = _absoluteOf(root, path);
    final directory = Directory(absolute);
    if (!directory.existsSync()) return ReferenceResolution.notFound;
    final List<FileSystemEntity> children;
    try {
      children = directory.listSync(followLinks: false);
    } on FileSystemException {
      return ReferenceResolution.notFound;
    }
    final entries =
        [
          for (final entity in children)
            if (!p.basename(entity.path).startsWith('.'))
              ReferenceFolderEntry(
                name: p.basename(entity.path),
                isDirectory: entity is Directory,
              ),
        ]..sort(
          (a, b) => switch ((a.isDirectory, b.isDirectory)) {
            (true, false) => -1,
            (false, true) => 1,
            _ => a.name.compareTo(b.name),
          },
        );
    return ReferenceResolution(
      status: ReferenceResolutionStatus.found,
      folderPath: _relativeOf(root, absolute),
      entries: entries,
    );
  }

  static ReferenceResolution _fileOf(
    String root,
    CodeReference reference,
    List<String> repoFiles,
  ) {
    final absolute = _absoluteOf(root, reference.path);
    if (File(absolute).existsSync()) {
      return ReferenceResolution(
        status: ReferenceResolutionStatus.found,
        targets: [_targetOf(root, absolute, reference.line, reference.lineEnd)],
      );
    }
    final wanted = p.normalize(
      reference.path.startsWith('./')
          ? reference.path.substring(2)
          : reference.path,
    );
    final matches =
        repoFiles
            .where((file) => file == wanted || file.endsWith('/$wanted'))
            .toList()
          ..sort((a, b) => a.length.compareTo(b.length));
    if (matches.isEmpty) return ReferenceResolution.notFound;
    return ReferenceResolution(
      status: ReferenceResolutionStatus.found,
      targets: [
        for (final match in matches.take(_maxMatches))
          _targetOf(
            root,
            p.join(root, match),
            reference.line,
            reference.lineEnd,
          ),
      ],
    );
  }

  static ReferenceTarget _targetOf(
    String root,
    String absolute,
    int? line,
    int? lineEnd,
  ) => ReferenceTarget(
    path: absolute,
    relativePath: _relativeOf(root, absolute),
    line: line,
    lineEnd: lineEnd,
  );

  static String _relativeOf(String root, String absolute) =>
      p.isWithin(root, absolute) ? p.relative(absolute, from: root) : absolute;

  /// Los archivos del repo, relativos a [root], sin lo que se genera ni las
  /// carpetas ocultas.
  static List<String> _indexOf(String root) {
    final files = <String>[];
    final pending = [(Directory(root), 0)];
    while (pending.isNotEmpty && files.length < _maxIndexedFiles) {
      final (directory, depth) = pending.removeLast();
      final List<FileSystemEntity> children;
      try {
        children = directory.listSync(followLinks: false);
      } on FileSystemException {
        continue;
      }
      for (final entity in children) {
        final name = p.basename(entity.path);
        if (name.startsWith('.')) continue;
        switch (entity) {
          case Directory() when depth < _maxDepth:
            if (!_skippedDirectories.contains(name)) {
              pending.add((entity, depth + 1));
            }
          case File():
            files.add(p.relative(entity.path, from: root));
          case _:
            break;
        }
      }
    }
    return files;
  }

  /// Dónde se define cada símbolo, recorriendo una vez los archivos de
  /// código.
  static Map<String, ReferenceResolution> _definitionsOf(
    String root,
    List<CodeReference> symbols,
    List<String> repoFiles,
  ) {
    final patterns = {
      for (final symbol in symbols) symbol.raw: _SymbolPatterns.of(symbol),
    };
    final hits = {
      for (final symbol in symbols) symbol.raw: <ReferenceTarget>[],
    };
    for (final relative in repoFiles) {
      if (!_sourceExtensions.contains(p.extension(relative))) continue;
      if (hits.values.every((found) => found.length >= _maxMatches)) break;
      final file = File(p.join(root, relative));
      final String text;
      try {
        if (file.lengthSync() > _maxScannedBytes) continue;
        text = file.readAsStringSync();
      } on FileSystemException {
        continue;
      } on FormatException {
        continue;
      }
      for (final MapEntry(key: raw, value: pattern) in patterns.entries) {
        final found = hits[raw] ?? [];
        if (found.length >= _maxMatches || !pattern.mayBeIn(text)) continue;
        final line = pattern.definitionLineIn(text);
        if (line == null) continue;
        found.add(_targetOf(root, file.path, line, null));
      }
    }
    return {
      for (final MapEntry(key: raw, value: found) in hits.entries)
        raw: found.isEmpty
            ? ReferenceResolution.notFound
            : ReferenceResolution(
                status: ReferenceResolutionStatus.found,
                targets: found,
              ),
    };
  }

  static ReferencePeekContent? _read(
    String path,
    int? line,
    int? lineEnd,
    bool hasChange,
    String? before,
  ) {
    final file = File(path);
    final String text;
    try {
      if (file.lengthSync() > _maxReadBytes) return null;
      text = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
    } on FileSystemException {
      return null;
    }
    if (text.contains('\u0000')) return null;
    final lines = text.split('\n');
    if (lines.length > 1 && lines.last.isEmpty) lines.removeLast();
    final from = line == null
        ? null
        : math.max(1, math.min(line, lines.length));
    final to = switch ((from, lineEnd)) {
      (final int start, final int end) when end >= start => math.min(
        end,
        lines.length,
      ),
      _ => from,
    };
    return ReferencePeekContent(
      lines: lines,
      hitFrom: from,
      hitTo: to,
      lineChange: switch ((from, to, hasChange)) {
        (null, _, _) || (_, null, _) => null,
        (_, _, false) => ReferenceLineChange.none,
        (final int start, final int end, true) => _changeOf(
          before ?? '',
          text,
          start,
          end,
        ),
      },
    );
  }

  /// Qué le pasó al tramo [from]–[to] (de 1 en adelante, en el archivo de
  /// ahora) entre [before] y [now]: nada, agregado, o cambiado (agregado
  /// junto a líneas que se quitaron). Null si el archivo es demasiado grande
  /// para compararlo.
  static ReferenceLineChange? _changeOf(
    String before,
    String now,
    int from,
    int to,
  ) {
    final diff = computeLineDiff(before, now);
    if (diff == null) return null;
    var current = 0;
    var touched = false;
    var replaced = false;
    var removedRun = false;
    for (final line in diff) {
      switch (line.type) {
        case LineDiffType.removed:
          removedRun = true;
        case LineDiffType.added:
          current++;
          if (current >= from && current <= to) {
            touched = true;
            replaced = replaced || removedRun;
          }
        case LineDiffType.unchanged:
          current++;
          removedRun = false;
      }
    }
    return switch ((touched, replaced)) {
      (false, _) => ReferenceLineChange.none,
      (true, true) => ReferenceLineChange.changed,
      (true, false) => ReferenceLineChange.added,
    };
  }
}

/// Cómo se reconoce la definición de un símbolo en un archivo de código: el
/// tipo (`class X`, `enum X`, `struct X`…) y el miembro o la función
/// (`X(`, `get X`, `X =`, `def X`, `func X`…). Una búsqueda de texto, no un
/// analizador: lo que no encuentra queda como texto en el chat.
class _SymbolPatterns {
  const _SymbolPatterns({
    required this.owner,
    required this.member,
    this.ownerDefinition,
    this.memberDefinitions = const [],
  });

  factory _SymbolPatterns.of(CodeReference symbol) {
    final owner = RegExp.escape(symbol.owner);
    final member = RegExp.escape(symbol.member);
    return _SymbolPatterns(
      owner: symbol.owner,
      member: symbol.member,
      ownerDefinition: owner.isEmpty
          ? null
          : RegExp(
              r'^[ \t]*(?:export\s+)?(?:(?:abstract|sealed|final|base|interface|'
              r'data|open|public|private|internal|pub(?:\(crate\))?|static|'
              r'partial)\s+)*(?:class|enum|mixin|extension(?:\s+type)?|struct|'
              r'interface|trait|protocol|type|typedef|object|record)\s+'
              '$owner'
              r'\b',
              multiLine: true,
            ),
      memberDefinitions: member.isEmpty
          ? const []
          : [
              RegExp(
                r'^[ \t]*(?:(?:export|async|static|public|private|protected|'
                r'internal|open|override|pub(?:\(crate\))?|suspend|inline)\s+)*'
                r'(?:def|func|fn|function|fun)\s+'
                '$member'
                r'\s*[<(]',
                multiLine: true,
              ),
              RegExp(
                r'^[ \t]*(?:(?:static|external|abstract|override)\s+)*'
                r'(?:[\w<>?,\[\]. ]+\s+)?(?:get|set)\s+'
                '$member'
                r'\b',
                multiLine: true,
              ),
              RegExp(
                r'^[ \t]*(?!return\b|await\b|throw\b|if\b|else\b|case\b|yield\b|'
                r'new\b|assert\b|while\b|for\b|switch\b)(?:(?:static|external|'
                r'abstract|public|private|protected|override|async|final|const|'
                r'factory)\s+)*[\w<>?,\[\].]+(?:<[^>\n]*>)?\??\s+'
                '$member'
                r'\s*(?:<[^>\n]*>)?\([^;\n]*$',
                multiLine: true,
              ),
              RegExp(
                r'^[ \t]*(?:(?:static|final|const|late|var|let|val|public|private|'
                r'protected|readonly)\s+)+(?:[\w<>?,\[\]]+\s+)?'
                '$member'
                r'\s*[=;:]',
                multiLine: true,
              ),
              RegExp(
                r'^[ \t]*(?:async\s+)?'
                '$member'
                r'\s*\([^)\n]*\)\s*(?::\s*[\w<>\[\]|, ]+)?\s*\{',
                multiLine: true,
              ),
              if (owner.isNotEmpty)
                RegExp(
                  r'^[ \t]*(?:const\s+|factory\s+)?'
                  '$owner\\.$member'
                  r'\s*\(',
                  multiLine: true,
                ),
            ],
    );
  }

  final String owner;
  final String member;
  final RegExp? ownerDefinition;
  final List<RegExp> memberDefinitions;

  /// Un descarte barato antes de las expresiones.
  bool mayBeIn(String text) =>
      text.contains(owner.isEmpty ? member : owner) &&
      (member.isEmpty || text.contains(member));

  /// La línea (de 1 en adelante) donde [text] define el símbolo, o null. En
  /// `Tipo.miembro`, el miembro tiene que estar en un archivo que define el
  /// tipo, después de su definición.
  int? definitionLineIn(String text) {
    final ownerMatch = ownerDefinition?.firstMatch(text);
    if (ownerDefinition != null && ownerMatch == null) return null;
    if (memberDefinitions.isEmpty) return _lineAt(text, ownerMatch?.start ?? 0);
    final from = ownerMatch?.start ?? 0;
    final starts = [
      for (final pattern in memberDefinitions)
        if (pattern.allMatches(text, from).firstOrNull case final match?)
          match.start,
    ];
    if (starts.isEmpty) return null;
    return _lineAt(text, starts.reduce(math.min));
  }

  static int _lineAt(String text, int offset) =>
      '\n'.allMatches(text.substring(0, offset)).length + 1;
}
