import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';

/// La lista de gestión de proyectos: qué proyectos deja ver la búsqueda y el
/// filtro, y los datos que muestra cada fila. Vive aparte de
/// [ProjectsViewModel] porque es solo la vista de catálogo; el estado sigue
/// siendo el de los proyectos.
extension ProjectsCatalogList on ProjectsViewModel {
  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'projects';
  static const filterRunning = 'running';
  static const filterLocked = 'locked';

  List<Project> get visibleProjects {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final project in data.projects)
        if (view.accepts(
          _searchText(project),
          tags: {
            if (hasRunningSession(project)) filterRunning,
            if (isProjectLocked(project)) filterLocked,
          },
        ))
          project,
    ];
  }

  int get totalCount => data.projects.length;

  /// Tiene una sesión corriendo ahora.
  bool hasRunningSession(Project project) =>
      project.sessions.any((session) => session.isRunning);

  bool isProjectLocked(Project project) => CatalogLocksService.instance.notifier
      .isLocked(CatalogLockKind.project, project.name);

  /// Los nombres de los workflows del proyecto, en su orden; los que ya no
  /// existen no se muestran.
  List<String> workflowNamesOf(Project project) {
    final workflows = WorkflowsService.instance.notifier.data.workflows;
    return [
      for (final id in project.workflowIds)
        ?workflows.where((workflow) => workflow.id == id).firstOrNull?.name,
    ];
  }

  String _searchText(Project project) =>
      [project.name, project.purpose, project.workingDirectory].join(' ');
}
