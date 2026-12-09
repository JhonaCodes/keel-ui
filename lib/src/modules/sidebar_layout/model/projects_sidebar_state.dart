/// Lo que el sidebar de proyectos tiene de propio: el texto de búsqueda.
///
/// Transitorio: una búsqueda no sobrevive a cerrar la app, así que no lleva
/// `toJson` / `fromJson`.
class ProjectsSidebarState {
  const ProjectsSidebarState({this.query = ''});

  /// Lo que se escribió en «Buscar proyectos», tal cual.
  final String query;

  ProjectsSidebarState copyWith({String? query}) =>
      ProjectsSidebarState(query: query ?? this.query);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectsSidebarState && query == other.query;

  @override
  int get hashCode => query.hashCode;
}
