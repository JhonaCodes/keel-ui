import 'package:keel_core/shared/shared.dart';

/// Lo que se lee del texto de un punto del plan tal como lo escribe quien
/// planifica: «Planificar CON-2798: propagar allowEnquiries…».
///
/// Puro: el mismo texto da siempre lo mismo, sin Flutter ni estado.
extension PlanItemText on String {
  /// Un ticket al estilo `CON-2798`, en cualquier parte del texto.
  static final _ticket = RegExp(r'\b[A-Z][A-Z0-9]+-\d+\b');

  /// Un issue de GitHub enlazado: `https://github.com/dueño/repo/issues/12`.
  static final _githubIssue = RegExp(
    r'https://github\.com/[\w.-]+/([\w.-]+)/issues/(\d+)',
  );

  /// Lo que separa el ticket del resto: «Planificar CON-2798: …».
  static final _edges = RegExp(r'^[\s·:\-–—|]+|[\s·:\-–—|]+$');
  static final _spaces = RegExp(r'\s+');

  /// Las marcas de markdown que en una línea corta solo ensucian.
  static final _markdownMarks = RegExp(r'`+|\*{1,2}');

  /// El ticket del punto: `CON-2798`, `repo#12` si enlaza un issue de
  /// GitHub, o vacío.
  String get planTicketKey {
    if (_ticket.firstMatch(this)?.group(0) case final key?) return key;
    final issue = _githubIssue.firstMatch(this);
    return issue == null ? '' : '${issue.group(1)}#${issue.group(2)}';
  }

  /// El enlace al issue de GitHub que trae el texto, o vacío.
  String get planGithubIssueUrl =>
      _githubIssue.firstMatch(this)?.group(0) ?? '';

  /// El verbo corto: lo que va antes del ticket («Planificar»). Sin esa
  /// forma, el texto entero en una línea.
  String get planShortTitle {
    final line = replaceAll(_markdownMarks, '').replaceAll(_spaces, ' ').trim();
    final match = _ticket.firstMatch(line) ?? _githubIssue.firstMatch(line);
    if (match == null) return line;
    final before = line.substring(0, match.start).replaceAll(_edges, '');
    if (before.isNotEmpty) return before;
    final after = line.substring(match.end).replaceAll(_edges, '');
    return after.isEmpty ? line : after;
  }

  /// De qué trata: lo que sigue al ticket («propagar allowEnquiries…»), o
  /// vacío.
  String get planTopic {
    final line = replaceAll(_markdownMarks, '').replaceAll(_spaces, ' ').trim();
    final match = _ticket.firstMatch(line) ?? _githubIssue.firstMatch(line);
    if (match == null) return '';
    return line.substring(match.end).replaceAll(_edges, '');
  }

  /// La primera palabra, sin mayúsculas ni tildes: con esto se reconoce el
  /// paso del flujo que hace el punto («Planificar» ↔ «Planificar el
  /// cambio»).
  String get planVerb =>
      normalizeForMatch(trim().split(_spaces).firstOrNull ?? '');
}
