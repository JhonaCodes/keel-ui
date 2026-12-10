import 'package:keel_ui/src/modules/agents/model/report_fence.dart';

/// Los ítems de un bloque de reporte en forma de lista (```verificacion,
/// ```contrafactuales): un ítem por chequeo o por cambio, cada uno con sus
/// campos `clave: valor`.
///
/// La forma que se le enseña al agente es la de una lista YAML:
///
/// ```text
/// - estado: ok
///   que: Analizador
///   resultado: No issues found!
/// ```
///
/// y para que no se rompa cuando la escribe distinto, también se lee:
///
/// - sin guiones: un ítem nuevo empieza cuando se repite una clave que el
///   ítem actual ya tiene;
/// - en una sola línea: `- estado: ok | que: Analizador | resultado: …`
///   (solo se corta en un ` | ` seguido de una clave conocida, así que un
///   comando con tuberías queda entero);
/// - con tildes, mayúsculas o espacios en la clave (`Qué`, `por qué`);
/// - un valor de varias líneas: una línea sin clave conocida continúa el
///   campo anterior, aunque tenga dos puntos («Expected: 2»).
extension ReportListItems on String {
  static final _itemMarker = RegExp(r'^\s*[-*•]\s+');
  static final _keyedLine = RegExp(r'^\s*([^\s:][^:]{0,24}?)\s*:\s?(.*)$');
  static const _accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };

  /// Los ítems del bloque. [aliases] lleva cada forma aceptada de una clave
  /// (ya normalizada: minúsculas, sin tildes, `_` por espacio) a su clave
  /// canónica; una clave que no está ahí no abre campo.
  List<List<ReportFenceField>> toReportItems(Map<String, String> aliases) {
    final items = <List<ReportFenceField>>[];
    var current = <ReportFenceField>[];

    void closeItem() {
      if (current.isNotEmpty) items.add(current);
      current = <ReportFenceField>[];
    }

    void addField(ReportFenceField field) {
      if (current.any((known) => known.key == field.key)) closeItem();
      current.add(field);
    }

    for (final rawLine in split('\n')) {
      if (rawLine.trim().isEmpty) continue;
      final startsItem = _itemMarker.hasMatch(rawLine);
      final line = rawLine.replaceFirst(_itemMarker, '');
      final fields = _fieldsOf(line, aliases);
      if (startsItem) closeItem();
      if (fields.isEmpty) {
        if (current.isEmpty) continue;
        final last = current.removeLast();
        current.add((
          key: last.key,
          value: [
            last.value,
            line.trim(),
          ].where((part) => part.isNotEmpty).join('\n'),
        ));
        continue;
      }
      fields.forEach(addField);
    }
    closeItem();
    return items;
  }

  /// La clave tal como se compara: minúsculas, sin tildes, `_` por espacio.
  String toReportKey() => trim()
      .toLowerCase()
      .split('')
      .map((char) => _accents[char] ?? char)
      .join()
      .replaceAll(RegExp(r'\s+'), '_');

  /// Los campos de una línea; vacío si la línea no abre con una clave
  /// conocida. Una línea con varios campos separados por ` | ` da varios.
  static List<ReportFenceField> _fieldsOf(
    String line,
    Map<String, String> aliases,
  ) {
    final segments = <ReportFenceField>[];
    var rest = line;
    while (rest.isNotEmpty) {
      final match = _keyedLine.firstMatch(rest);
      final key = aliases[(match?.group(1) ?? '').toReportKey()];
      if (match == null || key == null) break;
      final value = match.group(2) ?? '';
      final cut = _nextSegment(value, aliases);
      segments.add((key: key, value: value.substring(0, cut).trim()));
      rest = cut < value.length ? value.substring(cut + 3) : '';
    }
    return segments;
  }

  /// Dónde empieza el próximo campo de una línea compacta: el primer ` | `
  /// seguido de una clave conocida. El largo del valor si no hay otro.
  static int _nextSegment(String value, Map<String, String> aliases) {
    var from = 0;
    while (true) {
      final index = value.indexOf(' | ', from);
      if (index < 0) return value.length;
      final after = _keyedLine.firstMatch(value.substring(index + 3));
      if (aliases.containsKey((after?.group(1) ?? '').toReportKey())) {
        return index;
      }
      from = index + 3;
    }
  }
}
