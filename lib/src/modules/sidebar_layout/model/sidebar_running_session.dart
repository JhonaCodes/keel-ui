/// Una sesión que está corriendo un turno ahora, como fila de «En curso».
///
/// Estado transitorio de la barra: se arma en cada dibujo a partir de los
/// proyectos y nunca se guarda, así que no lleva `toJson` / `fromJson`.
class SidebarRunningSession {
  const SidebarRunningSession({
    required this.projectId,
    required this.projectName,
    required this.sessionId,
    required this.shortTitle,
    required this.title,
    required this.planDone,
    required this.planTotal,
  });

  final String projectId;
  final String projectName;
  final String sessionId;

  /// El ticket si el título lo trae; si no, el título entero.
  final String shortTitle;

  /// El título completo, para el tooltip.
  final String title;

  /// Puntos del plan cumplidos y puntos que cuentan como trabajo.
  final int planDone;
  final int planTotal;

  bool get hasPlan => planTotal > 0;

  SidebarRunningSession copyWith({
    String? projectId,
    String? projectName,
    String? sessionId,
    String? shortTitle,
    String? title,
    int? planDone,
    int? planTotal,
  }) => SidebarRunningSession(
    projectId: projectId ?? this.projectId,
    projectName: projectName ?? this.projectName,
    sessionId: sessionId ?? this.sessionId,
    shortTitle: shortTitle ?? this.shortTitle,
    title: title ?? this.title,
    planDone: planDone ?? this.planDone,
    planTotal: planTotal ?? this.planTotal,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidebarRunningSession &&
          projectId == other.projectId &&
          projectName == other.projectName &&
          sessionId == other.sessionId &&
          shortTitle == other.shortTitle &&
          title == other.title &&
          planDone == other.planDone &&
          planTotal == other.planTotal;

  @override
  int get hashCode => Object.hash(
    projectId,
    projectName,
    sessionId,
    shortTitle,
    title,
    planDone,
    planTotal,
  );
}
