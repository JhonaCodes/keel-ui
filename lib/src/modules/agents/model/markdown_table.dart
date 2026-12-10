/// Una tabla markdown (GFM) de un mensaje, leída para dibujarla como una
/// tarjeta por fila en vez de una grilla que se sale por la derecha.
///
/// [intro] es la línea que la presentaba («## Contrafactuales»,
/// «**Resultados:**»): pasa a ser el título de la tarjeta y deja de verse
/// arriba como párrafo suelto.
///
/// Transitorio: se lee del texto del mensaje en cada dibujo y no se guarda.
class MarkdownTable {
  const MarkdownTable({
    required this.headers,
    required this.rows,
    this.intro = '',
  });

  /// Lee el cuerpo de un bloque [MarkdownTableFences.fence]: las líneas que
  /// no son de la tabla, antes de ella, son la presentación.
  factory MarkdownTable.parse(String source) {
    final lines = source.split('\n').map((line) => line.trim()).toList();
    final introLines = lines.takeWhile((line) => !line.startsWith('|'));
    final tableLines = lines
        .skip(introLines.length)
        .where((line) => line.startsWith('|'))
        .toList();
    final cells = [
      for (final line in tableLines)
        if (!MarkdownTableFences.separatorRow.hasMatch(line))
          line.toTableCells(),
    ];
    return MarkdownTable(
      intro: introLines.where((line) => line.isNotEmpty).join(' '),
      headers: cells.firstOrNull ?? const [],
      rows: cells.skip(1).toList(),
    );
  }

  final String intro;
  final List<String> headers;
  final List<List<String>> rows;

  /// Cada fila como tarjeta: la primera columna es el título y las demás,
  /// «encabezado · valor». Una celda vacía no se muestra.
  List<MarkdownTableRecord> get records => [
    for (final row in rows)
      (
        title: row.firstOrNull ?? '',
        fields: [
          for (final (index, value) in row.indexed.skip(1))
            if (value.trim().isNotEmpty)
              (
                label: index < headers.length ? headers[index] : '',
                value: value,
                names: value.quotedNames,
              ),
        ],
      ),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarkdownTable &&
          intro == other.intro &&
          _sameCells([headers], [other.headers]) &&
          _sameCells(rows, other.rows);

  @override
  int get hashCode => Object.hash(
    intro,
    Object.hashAll(headers),
    Object.hashAll(rows.map(Object.hashAll)),
  );

  static bool _sameCells(List<List<String>> a, List<List<String>> b) =>
      a.length == b.length &&
      Iterable.generate(a.length).every(
        (row) =>
            a[row].length == b[row].length &&
            Iterable.generate(
              a[row].length,
            ).every((cell) => a[row][cell] == b[row][cell]),
      );
}

/// Un campo de una fila: el encabezado de su columna, el valor, y los
/// nombres entre comillas si el valor es una lista de ellos (se muestran
/// como fichas).
typedef MarkdownTableField = ({String label, String value, List<String> names});

/// Una fila como tarjeta.
typedef MarkdownTableRecord = ({String title, List<MarkdownTableField> fields});

/// Las tablas de un mensaje, sacadas del texto antes de que lo lea el
/// renderer de markdown: cada una pasa a un bloque cercado
/// ```keel-tabla que el hilo dibuja como tarjetas.
///
/// Se hace acá y no con el `tableBuilder` del renderer porque la tarjeta
/// lleva en su encabezado la línea que presentaba la tabla, y el builder
/// solo recibe las celdas. Lo que ya está adentro de un bloque cercado no
/// se toca: una tabla dentro de un ```md es contenido, no presentación.
extension MarkdownTableFences on String {
  static const fence = 'keel-tabla';

  static final separatorRow = RegExp(
    r'^\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$',
  );
  static final _fenceLine = RegExp(r'^\s*(```|~~~)');
  static final _heading = RegExp(r'^#{1,6}\s+(.+?)\s*#*$');
  static final _boldLine = RegExp(r'^\*\*(.+?)\*\*:?$');
  static const _maxIntroLength = 120;

  String withTablesAsFences() {
    if (!contains('|')) return this;
    final lines = split('\n');
    final output = <String>[];
    var inFence = false;
    var index = 0;
    while (index < lines.length) {
      final line = lines[index];
      if (_fenceLine.hasMatch(line)) inFence = !inFence;
      final startsTable =
          !inFence &&
          line.trimLeft().startsWith('|') &&
          index + 1 < lines.length &&
          separatorRow.hasMatch(lines[index + 1].trim());
      if (!startsTable) {
        output.add(line);
        index++;
        continue;
      }
      var end = index + 2;
      while (end < lines.length && lines[end].trimLeft().startsWith('|')) {
        end++;
      }
      final intro = _takeIntro(output);
      output
        ..add('```$fence')
        ..addAll([?intro])
        ..addAll(lines.sublist(index, end).map((row) => row.trim()))
        ..add('```');
      index = end;
    }
    return output.join('\n');
  }

  /// La línea que presenta la tabla, si la que la precede (con a lo sumo
  /// una línea en blanco en el medio) es un encabezado, una línea en
  /// negrita o una frase corta que termina en «:». Se saca de [output] para
  /// no mostrarla dos veces.
  static String? _takeIntro(List<String> output) {
    final blank = output.isNotEmpty && output.last.trim().isEmpty ? 1 : 0;
    if (output.length <= blank) return null;
    final candidate = output[output.length - 1 - blank].trim();
    final intro = switch (candidate) {
      _ when _heading.hasMatch(candidate) =>
        _heading.firstMatch(candidate)?.group(1),
      _ when _boldLine.hasMatch(candidate) =>
        _boldLine.firstMatch(candidate)?.group(1),
      _
          when candidate.endsWith(':') &&
              candidate.length <= _maxIntroLength &&
              !candidate.startsWith('|') &&
              !candidate.startsWith('```') =>
        candidate.substring(0, candidate.length - 1),
      _ => null,
    };
    if (intro == null) return null;
    output.removeRange(output.length - 1 - blank, output.length);
    return intro.replaceAll('**', '').trim().replaceFirst(RegExp(r':$'), '');
  }
}

/// Las celdas de una fila y las listas de nombres dentro de una celda.
extension MarkdownTableCell on String {
  static final _quoted = RegExp(r'"([^"]+)"|“([^”]+)”|«([^»]+)»');
  static final _separator = RegExp(r'^\s*(,|;|·|y|e|and|&)?\s*$');

  /// Las celdas de una fila `| a | b |`. Un `|` escapado (`\|`) o dentro de
  /// `código` no corta la celda.
  List<String> toTableCells() {
    final cells = <String>[];
    final cell = StringBuffer();
    var inCode = false;
    var escaped = false;
    for (final char in trim().split('')) {
      if (escaped) {
        cell.write(char);
        escaped = false;
        continue;
      }
      switch (char) {
        case r'\':
          escaped = true;
        case '`':
          inCode = !inCode;
          cell.write(char);
        case '|' when !inCode:
          cells.add(cell.toString().trim());
          cell.clear();
        default:
          cell.write(char);
      }
    }
    cells.add(cell.toString().trim());
    // El `|` del principio y el del final dejan una celda vacía en cada
    // punta: no son columnas.
    final hasLeading = trim().startsWith('|');
    final hasTrailing = trim().endsWith('|') && !trim().endsWith(r'\|');
    return cells.sublist(
      hasLeading ? 1 : 0,
      hasTrailing ? cells.length - 1 : cells.length,
    );
  }

  /// La celda sin las marcas de negrita ni de código: para el título de la
  /// fila y las etiquetas, que ya tienen su propio estilo.
  String get withoutInlineMarks =>
      replaceAll('**', '').replaceAll('`', '').trim();

  /// Los nombres entre comillas si la celda es una lista de ellos —«2
  /// tests: "shows Enquiry", "stays enquiry"»—; vacío si es texto común.
  /// Hacen falta dos o más: una sola cita es una frase, no una lista.
  List<String> get quotedNames {
    final matches = _quoted.allMatches(this).toList();
    if (matches.length < 2) return const [];
    final prefix = substring(0, matches.first.start).trim();
    if (prefix.isNotEmpty && !prefix.endsWith(':')) return const [];
    for (final (index, match) in matches.indexed.skip(1)) {
      final between = substring(matches[index - 1].end, match.start);
      if (!_separator.hasMatch(between)) return const [];
    }
    final tail = substring(matches.last.end).trim();
    if (tail.isNotEmpty && tail != '.') return const [];
    return [
      for (final match in matches)
        (match.group(1) ?? match.group(2) ?? match.group(3) ?? '').trim(),
    ];
  }
}
