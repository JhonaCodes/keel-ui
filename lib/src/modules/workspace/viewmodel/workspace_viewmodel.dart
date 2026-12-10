import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/remote_task_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/server_chat_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/requirements/viewmodel/requirements_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';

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

  void _show(WorkspaceLens lens) {
    if (data.lens == lens && data.boardId == null) return;
    updateState(WorkspaceState(lens: lens));
  }
}

mixin WorkspaceService {
  static final ReactiveNotifier<WorkspaceViewModel> instance =
      ReactiveNotifier<WorkspaceViewModel>(() => WorkspaceViewModel());
}
