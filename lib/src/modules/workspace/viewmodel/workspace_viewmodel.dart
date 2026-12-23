import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/boards/viewmodel/boards_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/remote_task_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/server_chat_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/requirements/viewmodel/requirements_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/last_screen.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/repository/last_screen_repository.dart';

/// El único que navega.
///
/// Cada `openX` hace las DOS cosas que antes estaban separadas: mueve la
/// selección en el ViewModel que corresponde y dice qué lente queda. Ese
/// divorcio era el bug: la fila de una sesión llamaba a `selectSession` y
/// nadie cambiaba el lente, así que tocarla con un tablero abierto no
/// navegaba a ningún lado.
///
/// Los ViewModels de abajo no saben que esto existe, y así queda: seleccionar
/// no es navegar. Un trabajo que entra por la API abre una sesión sin
/// arrastrarte a ella, y eso es lo correcto —no pediste ir.
class WorkspaceViewModel extends ViewModel<WorkspaceState> {
  WorkspaceViewModel() : super(const WorkspaceState());

  static const _lastScreen = LastScreenRepository();

  /// The open screen is one the person chose: they went to it, or it is the
  /// one they left. Until then there is nothing to remember, and writing it
  /// would erase the one still to be restored.
  bool _isChosen = false;

  @override
  void init() {}

  ProjectsViewModel get _projects => ProjectsService.instance.notifier;

  void openAgent(String agentId) {
    AgentsService.instance.notifier.selectAgent(agentId);
    _show(WorkspaceLens.agent);
  }

  void openRequirement(String requirementId) {
    RequirementsService.instance.notifier.select(requirementId);
    _show(WorkspaceLens.requirement);
  }

  /// Abrir un proyecto lo deja en su sesión activa, si tiene una: es lo que
  /// el dueño quiere ver primero (decisión del 2026-12-10). Sin sesión
  /// activa, en su Estado. Nunca crea una sesión vacía.
  void openProject(String projectId) {
    _projects.selectProject(projectId);
    final hasSession = _projects.data.projects
        .where((project) => project.id == projectId)
        .any((project) => project.activeSession != null);
    _show(hasSession ? WorkspaceLens.session : WorkspaceLens.projectState);
  }

  /// Cierra el proyecto abierto, como volver a tocar un canal en Slack: la
  /// barra lo pliega y el centro queda vacío.
  void closeProject() {
    _projects.clearSelectedProject();
    _show(WorkspaceLens.projectState);
  }

  void openProjectState(String projectId) {
    _projects.showProjectState(projectId);
    _show(WorkspaceLens.projectState);
  }

  void openBoards(String projectId) {
    _projects.selectProject(projectId);
    _show(WorkspaceLens.boards);
  }

  void openBoard(String boardId) {
    updateState(WorkspaceState(lens: WorkspaceLens.board, boardId: boardId));
    _choose();
  }

  /// Va a una sesión concreta de un proyecto concreto.
  ///
  /// Selecciona el PROYECTO además de la sesión: `selectSession` solo marca
  /// cuál está activa dentro del proyecto, y el área central dibuja la del
  /// proyecto seleccionado. Mientras todo lo que llamaba acá venía de un
  /// proyecto ya abierto eso no se notaba; desde un requerimiento —que vive
  /// en otro lente y apunta al proyecto DESTINO— se notaba enseguida.
  void openSession(String projectId, String sessionId) {
    _projects.selectProject(projectId);
    _projects.selectSession(projectId, sessionId);
    _show(WorkspaceLens.session);
  }

  /// Abre una sesión nueva y va a ella. Es el botón, no el alta: crearla
  /// desde la API o desde una tool de Keel AI no mueve lo que estás mirando.
  void openNewSession(String projectId) {
    _projects.selectProject(projectId);
    _projects.createSession(projectId);
    _show(WorkspaceLens.session);
  }

  /// Follows one task of the Keel API in the central area.
  void openRemoteTask(String taskId) {
    RemoteTaskService.instance.notifier.follow(taskId);
    _show(WorkspaceLens.remoteTask);
  }

  /// Talks to Keel AI on a keel-server node; with [nodeId] null, on the
  /// first one online.
  void openServerChat([String? nodeId]) {
    ServerChatService.instance.notifier.selectNode(nodeId);
    _show(WorkspaceLens.serverChat);
  }

  /// Writes down what is open now, for the next launch.
  Future<void> rememberScreen() async {
    if (!_isChosen) return;
    final projects = _projects.data;
    await _lastScreen.save(
      LastScreen(
        lens: data.lens,
        boardId: data.boardId,
        agentId: AgentsService.instance.notifier.data.selectedAgentId,
        projectId: projects.selectedProjectId,
        sessionId: projects.selectedProject?.activeSessionId,
        requirementId: RequirementsService.instance.notifier.data.selectedId,
      ),
    );
  }

  /// Opens the screen that was open when Keel closed, unless the person
  /// already went somewhere. What no longer exists is left out: a deleted
  /// session opens its project, and with nothing left it is the usual start.
  Future<void> restoreScreen() async {
    final agents = AgentsService.instance.notifier;
    final requirements = RequirementsService.instance.notifier;
    final boards = BoardsService.instance.notifier;
    final (last, _, _, _, _) = await (
      _lastScreen.load(),
      agents.ready,
      _projects.ready,
      requirements.ready,
      boards.ready,
    ).wait;
    if (_isChosen) return;
    _isChosen = true;
    if (last == null) return;

    final project = _projects.data.projects
        .where((project) => project.id == last.projectId)
        .firstOrNull;
    final agent = agents.data.agents
        .where((agent) => agent.id == last.agentId)
        .firstOrNull;
    final session = project?.sessions
        .where((session) => session.id == last.sessionId)
        .firstOrNull;
    if (project != null) _projects.selectProject(project.id);

    switch ((last.lens, project)) {
      // Only when it was the one on screen: opening a chat starts its process.
      case (WorkspaceLens.agent, _) when agent != null:
        openAgent(agent.id);
      case (WorkspaceLens.session, final project?) when session != null:
        openSession(project.id, session.id);
      case (WorkspaceLens.session, final project?):
        openProject(project.id);
      case (WorkspaceLens.projectState, final project?):
        openProjectState(project.id);
      case (WorkspaceLens.projectState, null):
        closeProject();
      case (WorkspaceLens.boards, final project?):
        openBoards(project.id);
      case (WorkspaceLens.board, _):
        if (boards.data.boards
                .where((board) => board.id == last.boardId)
                .firstOrNull
            case final board?) {
          openBoard(board.id);
        }
      case (WorkspaceLens.requirement, _):
        if (requirements.data.requirements
                .where((requirement) => requirement.id == last.requirementId)
                .firstOrNull
            case final requirement?) {
          openRequirement(requirement.id);
        }
      // The two remote ones hang from the account, which connects later and
      // may not: they open again from their list.
      case (
        WorkspaceLens.agent ||
            WorkspaceLens.session ||
            WorkspaceLens.boards ||
            WorkspaceLens.remoteTask ||
            WorkspaceLens.serverChat,
        _,
      ):
        break;
    }
  }

  void _show(WorkspaceLens lens) {
    if (data.lens != lens || data.boardId != null) {
      updateState(WorkspaceState(lens: lens));
    }
    _choose();
  }

  void _choose() {
    _isChosen = true;
    unawaited(rememberScreen());
  }
}

mixin WorkspaceService {
  static final ReactiveNotifier<WorkspaceViewModel> instance =
      ReactiveNotifier<WorkspaceViewModel>(() => WorkspaceViewModel());
}
