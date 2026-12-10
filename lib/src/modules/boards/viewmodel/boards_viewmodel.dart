import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/boards/model/board.dart';
import 'package:keel_core/modules/boards/model/board_run.dart';
import 'package:keel_core/modules/boards/service/boards_store.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

export 'package:keel_core/modules/boards/model/board_run.dart' show BoardsState;

/// Thin mirror over [BoardsStore] (keel_core): the real catalog and
/// action-run logic lives there so keel-server can run it
/// without Flutter.
class BoardsViewModel extends StoreMirrorViewModel<BoardsState> {
  BoardsViewModel() : super(BoardsStore.instance);

  Future<void> get ready => BoardsStore.instance.ready;

  /// La clave de la lista del banco en [CatalogListService] y sus filtros.
  static const listKey = 'boards';
  static const filterFailing = 'failing';

  /// Los tableros que deja ver la búsqueda y el filtro del banco, agrupados
  /// por proyecto en el orden de los proyectos. Un proyecto sin tableros
  /// visibles no aparece.
  List<({String projectName, List<Board> boards})> get visibleGroups {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final project in ProjectsService.instance.notifier.data.projects)
        if ([
              for (final board in data.forProject(project.id))
                if (view.accepts(
                  _searchText(board, project.name),
                  tags: {if (lastFailed(board)) filterFailing},
                ))
                  board,
            ]
            case final boards when boards.isNotEmpty)
          (projectName: project.name, boards: boards),
    ];
  }

  int get visibleCount =>
      visibleGroups.fold(0, (total, group) => total + group.boards.length);

  int get totalCount => data.boards.length;

  /// La corrida más nueva, si hubo alguna.
  BoardRun? lastRunOf(Board board) => data.runs[board.id]?.firstOrNull;

  /// La última corrida terminó con error.
  bool lastFailed(Board board) => !(lastRunOf(board)?.ok ?? true);

  /// Las corridas guardadas y cuántas fallaron.
  ({int total, int failed}) runCountOf(Board board) {
    final runs = data.runs[board.id] ?? const <BoardRun>[];
    return (total: runs.length, failed: runs.where((run) => !run.ok).length);
  }

  /// Alguna acción corre comandos en la máquina, no solo HTTP.
  bool runsCommands(Board board) =>
      board.actions.any((action) => action.runsCommands);

  bool isLocked(Board board, String projectName) =>
      CatalogLocksService.instance.notifier.isLocked(
        CatalogLockKind.board,
        catalogBoardLockName(projectName, board.name),
      );

  String _searchText(Board board, String projectName) => [
    board.name,
    board.note,
    projectName,
    ...board.actions.map((action) => action.label),
    ...board.fields.map((field) => field.label),
  ].join(' ');

  Board? boardById(String id) => BoardsStore.instance.boardById(id);

  Board? boardNamed(String projectId, String name) =>
      BoardsStore.instance.boardNamed(projectId, name);

  void upsert(Board board) => BoardsStore.instance.upsert(board);

  String? rename(String id, String name) =>
      BoardsStore.instance.rename(id, name);

  void deleteBoard(String id) => BoardsStore.instance.deleteBoard(id);

  void deleteBoardsOfProject(String projectId) =>
      BoardsStore.instance.deleteBoardsOfProject(projectId);

  Future<BoardRun?> run(
    String boardId,
    String actionId,
    Map<String, String> inputs,
  ) => BoardsStore.instance.run(boardId, actionId, inputs);
}

mixin BoardsService {
  static final ReactiveNotifier<BoardsViewModel> instance =
      ReactiveNotifier<BoardsViewModel>(() => BoardsViewModel());
}
