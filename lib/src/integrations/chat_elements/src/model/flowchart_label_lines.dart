/// Una etiqueta ya cortada en las líneas con que se escribe, y si hubo que
/// recortarla para que entrara.
typedef FlowchartWrappedLabel = ({List<String> lines, bool isTruncated});

/// El corte en líneas de la etiqueta de un nodo o de una arista.
extension FlowchartLabelLines on String {
  /// Las líneas de esta etiqueta: respeta los saltos que ya trae, corta por
  /// palabras a [width] caracteres y, si una palabra sola no entra (un
  /// `FormContext.isEnquiryOrderType`), la corta después de un `.`, `/`,
  /// `_`, `-` o `:` antes que en la mitad. Más de [maxLines] líneas no
  /// entran en la caja: la última termina en «…».
  FlowchartWrappedLabel toFlowchartLines({int width = 22, int maxLines = 3}) {
    final lines = [
      for (final paragraph in split('\n')) ..._wrap(paragraph, width),
    ];
    if (lines.length <= maxLines) return (lines: lines, isTruncated: false);
    final kept = lines.take(maxLines).toList();
    final last = kept.last;
    kept[maxLines - 1] =
        '${last.length < width ? last : last.substring(0, width - 1)}…';
    return (lines: kept, isTruncated: true);
  }

  static Iterable<String> _wrap(String paragraph, int width) sync* {
    var line = '';
    for (final word in paragraph.split(' ').where((word) => word.isNotEmpty)) {
      if (line.isNotEmpty && line.length + 1 + word.length <= width) {
        line = '$line $word';
        continue;
      }
      if (line.isNotEmpty) yield line;
      final chunks = _chunksOf(word, width);
      yield* chunks.take(chunks.length - 1);
      line = chunks.last;
    }
    if (line.isNotEmpty) yield line;
  }

  /// Una palabra en trozos de a lo sumo [width], cortando después de un
  /// separador si hay uno en el último tercio del trozo.
  static List<String> _chunksOf(String word, int width) {
    final chunks = <String>[];
    var rest = word;
    while (rest.length > width) {
      final cut = _separatorCut(rest, width) ?? width;
      chunks.add(rest.substring(0, cut));
      rest = rest.substring(cut);
    }
    return [...chunks, rest];
  }

  static int? _separatorCut(String word, int width) {
    for (var cut = width; cut > width ~/ 3; cut--) {
      if (_separators.contains(word[cut - 1])) return cut;
    }
    return null;
  }

  static const _separators = {'.', '/', '_', '-', ':'};
}
