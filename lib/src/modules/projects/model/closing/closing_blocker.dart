/// De dónde sale un bloqueo del cierre en rojo.
enum ClosingBlockerKind {
  /// Una línea ✗ del veredicto (o de un cierre bloqueado), como la escribió
  /// el agente.
  reported,

  /// Tests que fallan en la última corrida: el título dice cuántos.
  failedTests,
}

/// Lo que frenó la sesión: qué, dónde, por qué y qué hacer. Lo que no se
/// sabe va vacío y no se muestra.
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class ClosingBlocker {
  const ClosingBlocker({
    required this.kind,
    this.title = '',
    this.count = 0,
    this.where = '',
    this.why = '',
    this.todo = '',
  });

  final ClosingBlockerKind kind;

  /// En [ClosingBlockerKind.reported], lo que escribió el agente.
  final String title;

  /// En [ClosingBlockerKind.failedTests], cuántos fallan.
  final int count;
  final String where;
  final String why;
  final String todo;

  ClosingBlocker copyWith({
    ClosingBlockerKind? kind,
    String? title,
    int? count,
    String? where,
    String? why,
    String? todo,
  }) => ClosingBlocker(
    kind: kind ?? this.kind,
    title: title ?? this.title,
    count: count ?? this.count,
    where: where ?? this.where,
    why: why ?? this.why,
    todo: todo ?? this.todo,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClosingBlocker &&
          kind == other.kind &&
          title == other.title &&
          count == other.count &&
          where == other.where &&
          why == other.why &&
          todo == other.todo;

  @override
  int get hashCode => Object.hash(kind, title, count, where, why, todo);
}
