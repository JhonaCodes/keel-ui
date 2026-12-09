import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_project_tab.dart';

/// Las pestañas del proyecto abierto ya resueltas: cuál va marcada, cómo va
/// el Estado y cuántos tableros y sesiones hay.
///
/// Estado transitorio de dibujo, sin `toJson` / `fromJson`.
class SidebarTabsView {
  const SidebarTabsView({
    required this.statusOk,
    required this.statusPercent,
    required this.statusProblems,
    required this.boards,
    required this.sessions,
    this.selected,
  });

  /// Null cuando el centro no muestra nada de este proyecto.
  final SidebarProjectTab? selected;

  /// La carpeta de tareas está en forma.
  final bool statusOk;
  final int statusPercent;

  /// Cuántos chequeos fallan; cero si está en forma.
  final int statusProblems;

  final int boards;
  final int sessions;

  SidebarTabsView copyWith({
    SidebarProjectTab? selected,
    bool? statusOk,
    int? statusPercent,
    int? statusProblems,
    int? boards,
    int? sessions,
  }) => SidebarTabsView(
    selected: selected ?? this.selected,
    statusOk: statusOk ?? this.statusOk,
    statusPercent: statusPercent ?? this.statusPercent,
    statusProblems: statusProblems ?? this.statusProblems,
    boards: boards ?? this.boards,
    sessions: sessions ?? this.sessions,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidebarTabsView &&
          selected == other.selected &&
          statusOk == other.statusOk &&
          statusPercent == other.statusPercent &&
          statusProblems == other.statusProblems &&
          boards == other.boards &&
          sessions == other.sessions;

  @override
  int get hashCode => Object.hash(
    selected,
    statusOk,
    statusPercent,
    statusProblems,
    boards,
    sessions,
  );
}
