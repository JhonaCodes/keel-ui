import 'dart:async';
import 'dart:isolate';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/integrations/project_radar/project_radar.dart';
import 'package:keel_core/integrations/roadmap/roadmap_reading.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/roadmap/model/task_claim.dart';
import 'package:keel_ui/src/modules/projects/model/task_board.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

/// Lo que la vista de Estado tiene leído de la carpeta TASKS/ de un
/// proyecto, y el filtro que eligió el usuario.
class ProjectStatusState {
  const ProjectStatusState({
    this.path = '',
    this.roadmap = const [],
    this.check,
    this.readAt,
    this.filter = const {},
  });

  final String path;
  final List<RoadmapTask> roadmap;
  final RoadmapFormatCheck? check;
  final DateTime? readAt;

  /// Los estados a mostrar; vacío = todos.
  final Set<RoadmapState> filter;

  ProjectStatusState copyWith({
    String? path,
    List<RoadmapTask>? roadmap,
    RoadmapFormatCheck? check,
    DateTime? readAt,
    Set<RoadmapState>? filter,
  }) => ProjectStatusState(
    path: path ?? this.path,
    roadmap: roadmap ?? this.roadmap,
    check: check ?? this.check,
    readAt: readAt ?? this.readAt,
    filter: filter ?? this.filter,
  );
}

/// La vista de Estado de un proyecto: lee TASKS/ cada [floor] (y al abrirla),
/// arma el radar y el tablero de tareas por grupo, y guarda el filtro.
class ProjectStatusViewModel extends ViewModel<ProjectStatusState> {
  ProjectStatusViewModel() : super(const ProjectStatusState());

  /// Cada cuánto se vuelve a leer la carpeta como piso: lo que cambia afuera
  /// de la app (un `git pull`, otro agente) también tiene que verse.
  static const floor = Duration(seconds: 15);

  Timer? _timer;

  @override
  void init() {}

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Empieza a mirar [project]. Cambiar de proyecto limpia el filtro.
  void watch(Project project) {
    final path = project.workingDirectory;
    if (path != data.path) {
      updateSilently(ProjectStatusState(path: path));
    }
    _timer?.cancel();
    _timer = Timer.periodic(floor, (_) => unawaited(refresh()));
    unawaited(refresh());
  }

  void unwatch() {
    _timer?.cancel();
    _timer = null;
  }

  /// Vuelve a leer la carpeta TASKS/ del proyecto que se está mirando, en un
  /// isolate: leer y parsear cada tarea no tiene por qué frenar la UI.
  Future<void> refresh() async {
    final path = data.path;
    if (path.isEmpty) return;
    final (check, roadmap) = await Isolate.run(() {
      final check = checkRoadmapFormat(path);
      return (check, check.ok ? readRoadmap(path) : const <RoadmapTask>[]);
    });
    // Mientras leía, se pudo haber abierto otro proyecto.
    if (path != data.path) return;
    updateState(
      data.copyWith(check: check, roadmap: roadmap, readAt: DateTime.now()),
    );
  }

  /// Prende o apaga un estado en el filtro del tablero.
  void toggleFilter(RoadmapState state) {
    final next = {...data.filter};
    if (!next.remove(state)) next.add(state);
    updateState(data.copyWith(filter: next));
  }

  /// El radar del proyecto con lo que está leído.
  ProjectRadar radarFor(Project project, List<TaskClaim> claims) =>
      buildProjectRadar(
        project: project,
        roadmap: data.roadmap,
        claims: [
          for (final claim in claims)
            if (claim.projectPath.trim() == project.workingDirectory.trim())
              claim,
        ],
        totalSteps: ProjectsService.instance.notifier.nodeCountFor(project),
        now: DateTime.now(),
        hasRoadmap: data.check?.ok ?? false,
      );

  /// Las tareas por grupo, en el orden de las carpetas, con el filtro
  /// aplicado. Los grupos sin nada que mostrar no aparecen.
  List<TaskBoardGroup> taskGroups(ProjectRadar radar) {
    final working = {
      for (final item in radar.inProgress) item.taskPath: item.profileHandle,
    };
    final stuck = {for (final item in radar.stuck) item.taskPath: item.issues};
    final byFolder = <String, List<RoadmapTask>>{};
    for (final task in data.roadmap.where((entry) => !entry.isDraft)) {
      (byFolder[task.folder] ??= []).add(task);
    }
    final folders = byFolder.keys.toList()..sort();
    return [
      for (final folder in folders)
        if (_groupOf(folder, byFolder[folder]!, working, stuck) case final group
            when group.rows.isNotEmpty)
          group,
    ];
  }

  TaskBoardGroup _groupOf(
    String folder,
    List<RoadmapTask> tasks,
    Map<String, String> working,
    Map<String, List<RadarBlockerIssue>> stuck,
  ) {
    final sorted = [...tasks]..sort((a, b) => a.path.compareTo(b.path));
    return TaskBoardGroup(
      folder: folder,
      done: sorted.where((task) => task.state == RoadmapState.hecho).length,
      total: sorted.length,
      rows: [
        for (final task in sorted)
          if (data.filter.isEmpty || data.filter.contains(task.state))
            TaskBoardRow(
              path: task.path,
              title: task.title,
              fileName: task.path.split('/').last,
              state: task.state,
              workingHandle: working[task.path] ?? '',
              openBlockers: [
                for (final issue
                    in stuck[task.path] ?? const <RadarBlockerIssue>[])
                  (
                    reference: issue.reference,
                    detail: issue.detail,
                    broken: issue.kind != StuckKind.blocker,
                  ),
              ],
            ),
      ],
    );
  }
}

mixin ProjectStatusService {
  static final ReactiveNotifier<ProjectStatusViewModel> instance =
      ReactiveNotifier<ProjectStatusViewModel>(ProjectStatusViewModel.new);
}
