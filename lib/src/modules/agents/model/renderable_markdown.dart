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

  /// Un diagrama con un renglón corto justo arriba («Lógica del plan») lo
  /// lleva como título de su tarjeta: el renglón pasa a la cerca
  /// (```mermaid Lógica del plan) y deja de repetirse como párrafo suelto
  /// encima de la tarjeta.
  ///
  /// Solo se toma un renglón que es un párrafo propio y corto, o un
  /// encabezado; una frase larga, una lista o una tabla siguen siendo texto.
  /// Un bloque que todavía no cerró (el mensaje está llegando) no se toca.
  String withTitledDiagrams() {
    final lines = split('\n');
    final titled = <String>[];
    for (final (index, line) in lines.indexed) {
      final isClosedDiagram =
          line.trimRight() == '```mermaid' &&
          lines.skip(index + 1).any((next) => next.trim() == '```');
      final title = isClosedDiagram ? _takeTitle(titled) : '';
      titled.add(title.isEmpty ? line : '```mermaid $title');
    }
    return titled.join('\n');
  }

  static const _maxTitleLength = 60;
  static final _heading = RegExp(r'^#{1,6}\s+');
  static final _emphasis = RegExp(r'^(\*\*|__)(.*)\1$');
  static final _notTitle = RegExp(r'^\s*([-*+>|`]|\d+[.)]\s|!?\[)');

  /// Saca de [previous] el renglón que titula al diagrama que sigue (y el
  /// blanco entre los dos) y lo devuelve limpio; vacío si no hay uno.
  static String _takeTitle(List<String> previous) {
    var end = previous.length;
    if (end > 0 && previous[end - 1].trim().isEmpty) end--;
    if (end == 0) return '';
    final candidate = previous[end - 1].trim();
    final isOwnParagraph = end == 1 || previous[end - 2].trim().isEmpty;
    final isHeading = _heading.hasMatch(candidate);
    if (!isOwnParagraph && !isHeading) return '';
    if (_notTitle.hasMatch(candidate)) return '';
    final unwrapped = candidate.replaceFirst(_heading, '');
    final title = (_emphasis.firstMatch(unwrapped)?.group(2) ?? unwrapped)
        .replaceFirst(RegExp(r':$'), '')
        .trim();
    if (title.isEmpty || title.length > _maxTitleLength) return '';
    if (title.contains('`')) return '';
    previous.removeRange(end - 1, previous.length);
    return title;
  }
}

/// El renglón de apertura de un bloque cercado: ```mermaid Lógica del plan.
extension FenceInfo on String {
  /// El lenguaje: la primera palabra, en minúsculas.
  String get fenceLanguage => trim().split(_space).first.toLowerCase();

  /// Lo que sigue al lenguaje: el título que le puso
  /// [RenderableMarkdown.withTitledDiagrams]; vacío si no trae.
  String get fenceTitle {
    final info = trim();
    final space = info.indexOf(_space);
    return space < 0 ? '' : info.substring(space).trim();
  }

  static final _space = RegExp(r'\s+');
}
