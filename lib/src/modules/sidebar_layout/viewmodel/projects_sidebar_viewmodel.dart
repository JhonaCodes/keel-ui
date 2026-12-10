import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/integrations/roadmap/roadmap_reading.dart';
import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_plan_item.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/projects_sidebar_state.dart';
import 'package:keel_ui/src/modules/boards/viewmodel/boards_viewmodel.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_project_tab.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_running_session.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_session_item.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_session_state.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_tabs_view.dart';
import 'package:keel_ui/src/modules/workspace/model/running_work.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// La búsqueda del sidebar de proyectos y todo lo que el sidebar deriva de
/// los proyectos para dibujarse: qué se ve con la búsqueda puesta, qué está
/// corriendo, qué pestaña va marcada y cuántos problemas tiene el Estado.
///
/// El filtro vive acá y no en los widgets: la lista solo dibuja lo que esto
/// decide.
class ProjectsSidebarViewModel extends ViewModel<ProjectsSidebarState> {
  ProjectsSidebarViewModel() : super(const ProjectsSidebarState());

  /// Lo mismo que dura la insignia del radar en `ProjectsStore`: chequear el
  /// formato de la carpeta de tareas lee disco, y el sidebar se dibuja
  /// seguido.
  static const _statusTtl = Duration(seconds: 15);

  final _statusProblems = <String, ({DateTime at, int count})>{};

  ProjectsViewModel get _projects => ProjectsService.instance.notifier;

  WorkspaceViewModel get _navigator => WorkspaceService.instance.notifier;

  @override
  void init() {}

  void search(String query) => updateState(data.copyWith(query: query));

  void clearSearch() => updateState(const ProjectsSidebarState());

  String get _needle => data.query.trim().toLowerCase();

  bool get isSearching => _needle.isNotEmpty;

  bool _matches(String text) => text.toLowerCase().contains(_needle);

  /// Un proyecto se ve si su nombre coincide o si coincide alguna de sus
  /// sesiones: buscar una sesión tiene que mostrar dónde vive.
  bool showsProject(Project project) =>
      !isSearching ||
      _matches(project.name) ||
      project.sessions.any((session) => _matches(session.title));

  /// Los ids de los proyectos que se ven con la búsqueda actual.
  Set<String> visibleProjectIds(List<Project> projects) => {
    for (final project in projects)
      if (showsProject(project)) project.id,
  };

  /// Cuántas sesiones corren en cada proyecto que tiene alguna corriendo.
  Map<String, int> runningSessionsById(List<Project> projects) => {
    for (final project in projects)
      if (runningSessionsOf(project) case final running when running > 0)
        project.id: running,
  };

  /// Si la búsqueda no dejó ningún proyecto a la vista.
  bool hasNoMatches(List<Project> projects) =>
      isSearching && !projects.any(showsProject);

  /// Las filas de sesión del proyecto abierto: todas si el proyecto
  /// coincide por nombre con la búsqueda, y si no solo las que coinciden.
  List<SidebarSessionItem> sessionItemsOf(Project project, WorkspaceLens lens) {
    final everything = !isSearching || _matches(project.name);
    return [
      for (final session in project.sessions)
        if (everything || _matches(session.title))
          SidebarSessionItem(
            session: session,
            state: _stateOf(session),
            ticketId: _ticketOf(session.title),
            titleRest: _titleRestOf(session.title),
            planDone: _planDoneOf(session),
            planTotal: _planTotalOf(session),
            planRatio: _planRatioOf(session),
            isPlanComplete: _isPlanCompleteOf(session),
            isOpen: lens == .session && project.activeSessionId == session.id,
            // La activa y las que están corriendo despliegan su plan: elegir
            // otra sesión no tiene que esconder lo que sigue trabajando.
            showsPlan:
                project.activeSessionId == session.id ||
                (session.isRunning && session.plan.isNotEmpty),
          ),
    ];
  }

  /// Una fila por SESIÓN corriendo, en el orden de los proyectos.
  List<SidebarRunningSession> runningSessions(List<Project> projects) => [
    for (final project in projects)
      for (final session in project.sessions)
        if (session.isRunning &&
            (!isSearching || _matches(project.name) || _matches(session.title)))
          SidebarRunningSession(
            projectId: project.id,
            projectName: project.name,
            sessionId: session.id,
            shortTitle: _ticketOf(session.title) ?? session.title,
            title: session.title,
            planDone: _planDoneOf(session),
            planTotal: _planTotalOf(session),
          ),
  ];

  /// Qué pestaña del proyecto abierto va marcada según lo que muestra el
  /// centro. Fuera del proyecto, ninguna.
  SidebarProjectTab? tabFor(WorkspaceLens lens) => switch (lens) {
    .projectState => .status,
    .boards || .board => .boards,
    .session => .sessions,
    .agent || .requirement || .remoteTask || .serverChat => null,
  };

  /// La pestaña Sesiones abre la sesión activa, o la primera. Sin ninguna
  /// no abre nada —la lista ya muestra «+ Nueva sesión»—: crear una vacía
  /// por mirar llenaba la barra de sesiones que nadie pidió.
  void openSessionsTab(Project project) {
    final sessionId =
        project.activeSessionId ?? project.sessions.firstOrNull?.id;
    if (sessionId == null) return;
    _navigator.openSession(project.id, sessionId);
  }

  /// El proyecto que el centro está mostrando, si es que alguno.
  String? openProjectIdOf(WorkspaceState workspace, ProjectsState projects) =>
      workspace.isProjectScoped ? projects.selectedProjectId : null;

  /// Tocar el abierto lo cierra, como un canal en Slack: la barra lo pliega
  /// y deja de crecer.
  void toggleProject(String projectId, {required bool isOpen}) =>
      isOpen ? _navigator.closeProject() : _navigator.openProject(projectId);

  /// Cuántas sesiones corren en [project].
  int runningSessionsIn(Project project) => runningSessionsOf(project);

  /// Si algo corre en [project].
  bool isProjectRunning(Project project) => runningSessionsOf(project) > 0;

  /// Los ids de todos los proyectos: mover entre grupos los necesita.
  List<String> projectIdsOf(List<Project> projects) => [
    for (final project in projects) project.id,
  ];

  /// Los ids de los agentes sueltos: mover entre grupos los necesita.
  List<String> agentIdsOf(List<Agent> agents) => [
    for (final agent in agents) agent.id,
  ];

  /// Los agentes sueltos que están contestando ahora.
  Set<String> runningAgentIdsOf(List<Agent> agents) => runningAgentIds(agents);

  /// El agente suelto que el centro está mostrando, si es que alguno.
  String? openAgentIdOf(WorkspaceState workspace, String? selectedAgentId) =>
      workspace.lens == .agent ? selectedAgentId : null;

  /// Las pestañas del proyecto abierto, ya resueltas.
  SidebarTabsView tabsOf(Project project, WorkspaceLens lens) {
    final status = _statusOf(project);
    return SidebarTabsView(
      selected: tabFor(lens),
      statusOk: status.ok,
      statusPercent: status.percent,
      statusProblems: status.problems,
      boards: BoardsService.instance.notifier.data
          .forProject(project.id)
          .length,
      sessions: project.sessions.length,
    );
  }

  /// Renombra una sesión. Devuelve el error, o null: la convención de
  /// `InlineRenameField`.
  String? renameSession(String projectId, String sessionId, String name) {
    _projects.renameSession(projectId, sessionId, name);
    return null;
  }

  /// Cómo va el Estado del proyecto: el avance cuando la carpeta de tareas
  /// está en forma, o cuántos chequeos fallan cuando no.
  ({bool ok, int percent, int problems}) _statusOf(Project project) {
    final badge = _projects.radarBadgeFor(project);
    if (badge.ok) return (ok: true, percent: badge.percent, problems: 0);
    return (ok: false, percent: badge.percent, problems: _problemsOf(project));
  }

  int _problemsOf(Project project) {
    final now = DateTime.now();
    final cached = _statusProblems[project.id];
    if (cached != null && now.difference(cached.at) < _statusTtl) {
      return cached.count;
    }
    final findings = checkRoadmapFormat(project.workingDirectory).findings;
    // Sin hallazgos y aun así sin estar en forma es una carpeta sin tareas:
    // eso también es un problema, y uno solo.
    final count = findings.isEmpty ? 1 : findings.length;
    _statusProblems[project.id] = (at: now, count: count);
    return count;
  }

  /// Un identificador de ticket al estilo `CON-2797`, en cualquier parte del
  /// título.
  static final _ticket = RegExp(r'\b[A-Z][A-Z0-9]+-\d+\b');

  /// Lo que separa el ticket del resto cuando el título lo trae adelante.
  static final _leadingSeparators = RegExp(r'^[\s·:\-–—|]+');
  static final _spaces = RegExp(r'\s{2,}');

  static String? _ticketOf(String title) => _ticket.firstMatch(title)?.group(0);

  /// El título sin el ticket, para escribirlo después de él.
  static String _titleRestOf(String title) {
    final ticket = _ticketOf(title);
    if (ticket == null) return title;
    return title
        .replaceFirst(ticket, '')
        .replaceFirst(_leadingSeparators, '')
        .replaceAll(_spaces, ' ')
        .trim();
  }

  static SidebarSessionState _stateOf(Session session) =>
      switch (session.status) {
        .finished => .finished,
        .failed => .failed,
        .running when session.isRunning => .working,
        .running => .idle,
      };

  static int _planDoneOf(Session session) => session.plan.doneCount;

  /// Lo descartado no se hace, así que no entra en el total.
  static int _planTotalOf(Session session) =>
      session.plan.length - session.plan.discardedCount;

  static double _planRatioOf(Session session) {
    final total = _planTotalOf(session);
    if (total == 0) return 0;
    return (_planDoneOf(session) / total).clamp(0, 1).toDouble();
  }

  static bool _isPlanCompleteOf(Session session) {
    final total = _planTotalOf(session);
    return total > 0 && _planDoneOf(session) >= total;
  }
}

mixin ProjectsSidebarService {
  static final ReactiveNotifier<ProjectsSidebarViewModel> instance =
      ReactiveNotifier<ProjectsSidebarViewModel>(ProjectsSidebarViewModel.new);
}
