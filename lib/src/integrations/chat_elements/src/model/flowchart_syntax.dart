import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_edge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_graph.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_group.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_node.dart';

/// Lectura de un `flowchart` / `graph` de mermaid.
extension FlowchartSyntax on String {
  /// El flowchart que describe este código, o null si no es un flowchart o
  /// trae algo que este lector no entiende. Null no es un error: el bloque se
  /// dibuja por el camino de siempre (la imagen de mermaid.ink), así que ante
  /// la duda se devuelve null en vez de dibujar un diagrama a medias.
  ///
  /// Entiende la dirección (`TD`, `TB`, `BT`, `LR`, `RL`), los nodos `A`,
  /// `A[texto]`, `A(texto)`, `A([texto])`, `A((texto))`, `A{texto}`,
  /// `A{{texto}}`, `A[[texto]]`, `A>texto]` y sus variantes con comillas,
  /// los saltos `<br>` y `\n`, las aristas `-->`, `---`, `-.->`, `==>`,
  /// `~~~` con o sin texto (`-->|sí|`, `-- sí -->`), las cadenas
  /// `A --> B --> C`, `A & B --> C` y los `subgraph … end`. Lo que solo da
  /// estilo o comportamiento (`classDef`, `class`, `style`, `linkStyle`,
  /// `click`) y los comentarios `%%` se saltean.
  FlowchartGraph? toFlowchartGraph() => _FlowchartReader().read(this);
}

/// Un recorrido de lectura: se crea uno por bloque y se descarta.
class _FlowchartReader {
  /// Más que esto no entra legible en una tarjeta del hilo: mejor la imagen.
  static const _maxNodes = 150;

  static final _header = RegExp(
    r'^(?:flowchart|graph)(?:\s+(TD|TB|BT|LR|RL))?$',
    caseSensitive: false,
  );
  static final _ignored = RegExp(
    r'^(?:classDef|class|style|linkStyle|click|accTitle|accDescr|direction)\b',
  );
  static final _subgraph = RegExp(r'^subgraph\b\s*(.*)$');
  static final _subgraphWithTitle = RegExp(r'^([^\s\[]+)\s*\[(.*)\]$');
  static final _nodeId = RegExp(
    r'[\p{L}\p{N}_]+(?:[.\-][\p{L}\p{N}_]+)*',
    unicode: true,
  );
  static final _className = RegExp(r':::[\w-]+');
  static final _textLinkOpener = RegExp(
    r'(<?)(--(?=\s)|==(?=\s)|-\.(?![-.>]))\s*',
  );
  static final _link = RegExp(r'(<)?(-{2,}|={2,}|-\.+-|~{3,})(>|o|x)?');
  static final _lineBreak = RegExp(r'<br\s*/?>', caseSensitive: false);
  static final _htmlTag = RegExp(r'</?[a-zA-Z][^>]*>');
  static final _numericEntity = RegExp(r'[&#]#?(\d+);');
  static final _iconToken = RegExp(r'fa[bsr]?:fa-[\w-]+\s*');

  /// Los textos de arista: de `--` a `-->`/`---`, de `==` a `==>`/`===`,
  /// de `-.` a `.->`/`.-` (este último también sin espacios:
  /// `-.solo migración.->`).
  static final _textLinkClosers = {
    '--': RegExp(r'\s(-{2,}[>ox]|-{3,})'),
    '==': RegExp(r'\s(={2,}[>ox]|={3,})'),
    '-.': RegExp(r'(\.+-+[>ox]?)'),
  };

  /// Abridor de forma → (cierre, forma). Los de dos caracteres van antes
  /// que los de uno: `([` antes que `(`.
  static const _shapes = [
    ('([', ['])'], FlowchartNodeShape.stadium),
    ('((', ['))'], FlowchartNodeShape.circle),
    ('[[', [']]'], FlowchartNodeShape.subroutine),
    ('[(', [')]'], FlowchartNodeShape.rounded),
    ('[/', ['/]', r'\]'], FlowchartNodeShape.box),
    (r'[\', [r'\]', '/]'], FlowchartNodeShape.box),
    ('{{', ['}}'], FlowchartNodeShape.decision),
    ('[', [']'], FlowchartNodeShape.box),
    ('(', [')'], FlowchartNodeShape.rounded),
    ('{', ['}'], FlowchartNodeShape.decision),
    ('>', [']'], FlowchartNodeShape.flag),
  ];

  final _nodes = <String, FlowchartNode>{};
  final _edges = <FlowchartEdge>[];
  final _groupTitles = <String, String>{};
  final _groupParents = <String, String>{};
  final _openGroups = <String>[];
  final _membership = <String, String>{};
  var _direction = FlowchartDirection.down;

  FlowchartGraph? read(String code) {
    final lines = _linesOf(code);
    if (lines.isEmpty) return null;
    // `graph TD; A --> B` trae la primera sentencia en el mismo renglón.
    final first = lines.first;
    final cut = first.indexOf(';');
    final header = _header.firstMatch(
      (cut < 0 ? first : first.substring(0, cut)).trim(),
    );
    if (header == null) return null;
    _direction = _directionOf(header.group(1)?.toUpperCase() ?? 'TD');

    final rest = [
      if (cut >= 0 && first.substring(cut + 1).trim().isNotEmpty)
        first.substring(cut + 1).trim(),
      ...lines.skip(1),
    ];
    for (final line in rest) {
      if (!_readLine(line)) return null;
    }
    final isReadable =
        _openGroups.isEmpty &&
        _nodes.isNotEmpty &&
        _nodes.length <= _maxNodes &&
        // Una arista hacia un subgraph no tiene nodo donde llegar.
        !_nodes.keys.any(_groupTitles.containsKey);
    if (!isReadable) return null;

    return FlowchartGraph(
      direction: _direction,
      nodes: _nodes.values.toList(),
      edges: _edges,
      groups: [
        for (final MapEntry(key: id, value: title) in _groupTitles.entries)
          FlowchartGroup(
            id: id,
            title: title,
            parentId: _groupParents[id] ?? '',
            nodeIds: [
              for (final MapEntry(key: node, value: group)
                  in _membership.entries)
                if (group == id) node,
            ],
          ),
      ],
    );
  }

  static FlowchartDirection _directionOf(String code) => switch (code) {
    'BT' => FlowchartDirection.up,
    'LR' => FlowchartDirection.right,
    'RL' => FlowchartDirection.left,
    _ => FlowchartDirection.down,
  };

  /// Los renglones con algo: sin comentarios `%%`, sin el bloque de
  /// configuración `%%{init}%%`, sin el `;` del final.
  static List<String> _linesOf(String code) => [
    for (final line in code.split('\n'))
      if (line.trim().replaceFirst(_trailingSemicolons, '').trim()
          case final statement
          when statement.isNotEmpty && !statement.startsWith('%%'))
        statement,
  ];

  static final _trailingSemicolons = RegExp(r';+$');

  /// Un renglón: una sentencia, o varias separadas por `;`. Un `;` también
  /// puede estar dentro del texto de una arista (`-.solo lectura; cuota.->`):
  /// por eso primero se intenta el renglón entero como una cadena, y recién
  /// si no se entiende se parte.
  bool _readLine(String line) {
    if (!line.contains(';')) return _readStatement(line);
    if (_readChain(_Cursor(line))) return true;
    return _splitOnSemicolons(line).every(_readStatement);
  }

  static Iterable<String> _splitOnSemicolons(String line) sync* {
    var depth = 0;
    var isQuoted = false;
    var isPiped = false;
    var start = 0;
    for (var index = 0; index < line.length; index++) {
      switch (line[index]) {
        case '"':
          isQuoted = !isQuoted;
        case '|' when !isQuoted:
          isPiped = !isPiped;
        case '[' || '(' || '{' when !isQuoted:
          depth++;
        case ']' || ')' || '}' when !isQuoted && depth > 0:
          depth--;
        case ';' when !isQuoted && !isPiped && depth == 0:
          final statement = line.substring(start, index).trim();
          if (statement.isNotEmpty) yield statement;
          start = index + 1;
      }
    }
    final last = line.substring(start).trim();
    if (last.isNotEmpty) yield last;
  }

  bool _readStatement(String statement) {
    if (statement == 'end') return _closeGroup();
    if (_ignored.hasMatch(statement)) return true;
    if (_subgraph.firstMatch(statement) case final match?) {
      _openGroup(match.group(1)?.trim() ?? '');
      return true;
    }
    return _readChain(_Cursor(statement));
  }

  void _openGroup(String declaration) {
    final (id, title) = switch (_subgraphWithTitle.firstMatch(declaration)) {
      final match? => (match.group(1) ?? '', _decode(match.group(2) ?? '')),
      null when declaration.startsWith('"') => (
        'subgraph${_groupTitles.length}',
        _decode(declaration),
      ),
      null when declaration.isEmpty => ('subgraph${_groupTitles.length}', ''),
      null => (declaration, _decode(declaration)),
    };
    _groupTitles[id] = title;
    _groupParents[id] = _openGroups.lastOrNull ?? '';
    _openGroups.add(id);
  }

  /// Un `end` sin `subgraph` abierto no se entiende.
  bool _closeGroup() {
    if (_openGroups.isEmpty) return false;
    _openGroups.removeLast();
    return true;
  }

  /// `A --> B -- sí --> C & D`: cada eslabón une todos los nodos de un lado
  /// con todos los del otro. Se guarda solo si la sentencia entera se
  /// entendió: una a medias no deja nodos ni aristas sueltos.
  bool _readChain(_Cursor cursor) {
    final mentions = <(String, _ShapeRead)>[];
    final edges = <FlowchartEdge>[];
    final first = _readNodeGroup(cursor, mentions);
    if (first == null) return false;
    var sources = first;
    while (!cursor.isDone) {
      final link = _readLink(cursor);
      if (link == null) return false;
      final targets = _readNodeGroup(cursor, mentions);
      if (targets == null) return false;
      for (final from in sources) {
        for (final to in targets) {
          edges.add(link.copyWith(from: from, to: to));
        }
      }
      sources = targets;
    }
    for (final (id, read) in mentions) {
      _remember(id, read);
    }
    _edges.addAll(edges);
    return true;
  }

  List<String>? _readNodeGroup(
    _Cursor cursor,
    List<(String, _ShapeRead)> mentions,
  ) {
    final first = _readNode(cursor, mentions);
    if (first == null) return null;
    final ids = [first];
    while (cursor.skipSpaces().consume('&')) {
      final next = _readNode(cursor, mentions);
      if (next == null) return null;
      ids.add(next);
    }
    return ids;
  }

  String? _readNode(_Cursor cursor, List<(String, _ShapeRead)> mentions) {
    final id = cursor.skipSpaces().match(_nodeId)?.group(0);
    if (id == null) return null;
    final read = _readShape(cursor);
    if (read is _BrokenShape) return null;
    cursor.match(_className);
    mentions.add((id, read));
    return id;
  }

  _ShapeRead _readShape(_Cursor cursor) {
    for (final (opener, closers, shape) in _shapes) {
      if (!cursor.consume(opener)) continue;
      final label = cursor.peek('"')
          ? cursor.readQuoted()
          : cursor.readBalanced(closers);
      if (label == null) return const _BrokenShape();
      cursor.skipSpaces();
      final isClosed = closers.any(cursor.consume);
      return isClosed
          ? _DeclaredShape(label: _decode(label), shape: shape)
          : const _BrokenShape();
    }
    return const _NoShape();
  }

  void _remember(String id, _ShapeRead read) {
    final known = _nodes[id];
    _nodes[id] = switch (read) {
      _DeclaredShape(:final label, :final shape) => FlowchartNode(
        id: id,
        label: label.isEmpty ? id : label,
        shape: shape,
      ),
      _NoShape() || _BrokenShape() => known ?? FlowchartNode(id: id, label: id),
    };
    // Un nodo es del primer subgraph que lo nombra.
    if (_openGroups.lastOrNull case final group?) {
      _membership.putIfAbsent(id, () => group);
    }
  }

  FlowchartEdge? _readLink(_Cursor cursor) {
    cursor.skipSpaces();
    if (cursor.match(_textLinkOpener) case final opener?) {
      final closer = _textLinkClosers[opener.group(2)];
      final text = closer == null ? null : cursor.readUntilPattern(closer);
      if (text == null) return null;
      final arrow = text.closer;
      return FlowchartEdge(
        from: '',
        to: '',
        label: _decode(text.text),
        stroke: _strokeOf(opener.group(2) ?? ''),
        hasArrow: !arrow.endsWith('-') && !arrow.endsWith('='),
        hasStartArrow: opener.group(1) == '<',
      );
    }
    final link = cursor.match(_link);
    if (link == null) return null;
    final body = link.group(2) ?? '';
    final head = link.group(3);
    // `--` y `==` solos no son una arista: les falta la punta o un guion.
    if (head == null && (body == '--' || body == '==')) return null;
    final hasPipe = cursor.skipSpaces().consume('|');
    final label = hasPipe ? cursor.readUntil('|') : '';
    if (label == null || (hasPipe && !cursor.consume('|'))) return null;
    return FlowchartEdge(
      from: '',
      to: '',
      label: _decode(label),
      stroke: _strokeOf(body),
      hasArrow: head != null,
      hasStartArrow: link.group(1) == '<',
    );
  }

  static FlowchartEdgeStroke _strokeOf(String body) => switch (body) {
    _ when body.startsWith('~') => FlowchartEdgeStroke.invisible,
    _ when body.startsWith('=') => FlowchartEdgeStroke.thick,
    _ when body.contains('.') => FlowchartEdgeStroke.dotted,
    _ => FlowchartEdgeStroke.solid,
  };

  /// El texto como se lee: sin comillas ni etiquetas HTML, con los `<br>` y
  /// los `\n` como saltos, y las entidades (`&quot;`, `#quot;`, `&#35;`)
  /// resueltas.
  static String _decode(String raw) {
    var text = raw.trim();
    if (text.length > 1 && text.startsWith('"') && text.endsWith('"')) {
      text = text.substring(1, text.length - 1);
    }
    if (text.length > 1 && text.startsWith('`') && text.endsWith('`')) {
      text = text.substring(1, text.length - 1).replaceAll('**', '');
    }
    text = text
        .replaceAll(_lineBreak, '\n')
        .replaceAll(r'\n', '\n')
        .replaceAll(_htmlTag, '')
        .replaceAll(_iconToken, '')
        .replaceAllMapped(
          _numericEntity,
          (match) => String.fromCharCode(int.parse(match.group(1) ?? '32')),
        );
    for (final (entity, character) in _entities) {
      text = text.replaceAll(entity, character);
    }
    return text
        .split('\n')
        .map((line) => line.trim().replaceAll(RegExp(r'\s+'), ' '))
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  static const _entities = [
    ('&quot;', '"'),
    ('#quot;', '"'),
    ('&lt;', '<'),
    ('#lt;', '<'),
    ('&gt;', '>'),
    ('#gt;', '>'),
    ('&apos;', "'"),
    ('&nbsp;', ' '),
    ('&amp;', '&'),
    ('#amp;', '&'),
  ];
}

/// Lo que se leyó después del id de un nodo.
sealed class _ShapeRead {
  const _ShapeRead();
}

/// El nodo se nombró solo por su id: conserva lo que ya tenía.
class _NoShape extends _ShapeRead {
  const _NoShape();
}

/// Una forma abierta que no se cerró: la sentencia no se entiende.
class _BrokenShape extends _ShapeRead {
  const _BrokenShape();
}

/// El texto y la forma que trae un nodo entre sus delimitadores.
class _DeclaredShape extends _ShapeRead {
  const _DeclaredShape({required this.label, required this.shape});

  final String label;
  final FlowchartNodeShape shape;
}

/// Un cursor sobre una sentencia: avanza a medida que se lee.
class _Cursor {
  _Cursor(this.text);

  final String text;
  var _position = 0;

  bool get isDone => skipSpaces()._position >= text.length;

  _Cursor skipSpaces() {
    while (_position < text.length && text[_position].trim().isEmpty) {
      _position++;
    }
    return this;
  }

  bool peek(String expected) => text.startsWith(expected, _position);

  bool consume(String expected) {
    if (!peek(expected)) return false;
    _position += expected.length;
    return true;
  }

  RegExpMatch? match(RegExp pattern) {
    final found = pattern.matchAsPrefix(text, _position);
    if (found == null) return null;
    _position = found.end;
    return found as RegExpMatch;
  }

  /// Lo que hay hasta [end], que queda sin leer; null si no aparece.
  String? readUntil(String end) {
    final at = text.indexOf(end, _position);
    if (at < 0) return null;
    final read = text.substring(_position, at);
    _position = at;
    return read;
  }

  /// Lo que hay hasta el primero de [ends] que no cierra un corchete
  /// abierto adentro del texto (`D[label = data['label']]`), que queda sin
  /// leer; null si no aparece.
  String? readBalanced(List<String> ends) {
    final closing = ends.first[ends.first.length - 1];
    final opening = _openingOf[closing];
    var depth = 0;
    for (var index = _position; index < text.length; index++) {
      if (depth == 0 && ends.any((end) => text.startsWith(end, index))) {
        final read = text.substring(_position, index);
        _position = index;
        return read;
      }
      final character = text[index];
      if (character == opening) {
        depth++;
      } else if (character == closing && depth > 0) {
        depth--;
      }
    }
    return null;
  }

  static const _openingOf = {']': '[', ')': '(', '}': '{'};

  /// Un texto entre comillas dobles, sin las comillas.
  String? readQuoted() {
    if (!consume('"')) return null;
    final quoted = readUntil('"');
    return quoted != null && consume('"') ? quoted : null;
  }

  /// El texto hasta donde empieza [closer], y el cierre que encontró.
  ({String text, String closer})? readUntilPattern(RegExp closer) {
    final found = closer.allMatches(text, _position).firstOrNull;
    if (found == null) return null;
    final read = text.substring(_position, found.start);
    _position = found.end;
    return (text: read, closer: found.group(1) ?? '');
  }
}
