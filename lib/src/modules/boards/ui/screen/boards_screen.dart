import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

import 'package:keel_core/modules/boards/model/board.dart';
import 'package:keel_core/modules/boards/model/board_run.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/boards/ui/screen/board_form_screen.dart';
import 'package:keel_ui/src/modules/boards/ui/widget/delete_board_dialog.dart';
import 'package:keel_ui/src/modules/boards/viewmodel/boards_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';

/// El banco: todos los tableros, agrupados por proyecto.
///
/// El lugar donde se usan es el sidebar del proyecto. Este es para
/// ordenarlos: verlos todos juntos, renombrar, borrar lo que quedó de una
/// prueba de hace tres semanas.
class BoardsScreen extends StatelessWidget {
  const BoardsScreen({super.key, required this.onOpen});

  /// Abrir un tablero cierra el panel: lo que se usa es el tablero, no la
  /// lista.
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogLocksViewModel, CatalogLocksState>(
      // Los candados cambian el filtro «Bloqueados»: sin este builder la
      // lista no se enteraba hasta volver a entrar.
      viewmodel: CatalogLocksService.instance.notifier,
      build: (locks, lockViewModel, keep) =>
          ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
            viewmodel: CatalogListService.instance.notifier,
            build: (lists, catalog, keep) =>
                ReactiveViewModelBuilder<BoardsViewModel, BoardsState>(
                  viewmodel: BoardsService.instance.notifier,
                  build: (state, viewmodel, keep) => CatalogListScaffold(
                    listKey: BoardsViewModel.listKey,
                    title: t.pageTitleTestBoard,
                    searchHint: t.boardsSearchHint,
                    countLabel: t.catalogCount(
                      viewmodel.visibleCount,
                      viewmodel.totalCount,
                    ),
                    filters: [
                      CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                      CatalogFilter(
                        BoardsViewModel.filterFailing,
                        t.boardsFilterFailing,
                      ),
                    ],
                    child: _BoardsList(
                      groups: viewmodel.visibleGroups,
                      empty: state.boards.isEmpty,
                      query: lists.viewOf(BoardsViewModel.listKey).query,
                      onOpen: onOpen,
                    ),
                  ),
                ),
          ),
    );
  }
}

class _BoardsList extends StatelessWidget {
  const _BoardsList({
    required this.groups,
    required this.empty,
    required this.query,
    required this.onOpen,
  });

  final List<({String projectName, List<Board> boards})> groups;
  final bool empty;
  final String query;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.labelNoBoardsYet,
        body: t.messageNoBoardsExplainer,
      );
    }
    if (groups.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [
        ...groups.map(
          (group) => _BoardGroup(
            projectName: group.projectName,
            boards: group.boards,
            onOpen: onOpen,
          ),
        ),
      ],
    );
  }
}

/// Los tableros de un proyecto, con su título.
class _BoardGroup extends StatelessWidget {
  const _BoardGroup({
    required this.projectName,
    required this.boards,
    required this.onOpen,
  });

  final String projectName;
  final List<Board> boards;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      CatalogGroupHeader(
        label: AppLocalizations.of(
          context,
        ).boardsGroup(projectName, boards.length),
      ),
      ...boards.map(
        (board) => _BoardTile(
          board: board,
          projectName: projectName,
          onOpen: () {
            Navigator.of(context).pop();
            onOpen(board.id);
          },
        ),
      ),
    ],
  );
}

/// Un tablero en una línea: «campos · acciones · cómo terminó la última
/// corrida», con «Abrir» al frente porque es lo que se hace con un tablero.
class _BoardTile extends StatelessWidget {
  const _BoardTile({
    required this.board,
    required this.projectName,
    required this.onOpen,
  });

  final Board board;
  final String projectName;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = BoardsService.instance.notifier;
    final locked = viewmodel.isLocked(board, projectName);
    final lastRun = viewmodel.lastRunOf(board);
    return CatalogRow(
      listKey: BoardsViewModel.listKey,
      id: board.id,
      name: board.name,
      leading: viewmodel.runsCommands(board)
          ? Tooltip(
              message: t.boardsRunsCommands,
              child: const Icon(
                Icons.terminal_outlined,
                size: 13,
                color: AppColors.inkFaint,
              ),
            )
          : null,
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              t.boardsFields(board.fields.length),
              t.boardsActions(board.actions.length),
            ].join(' · '),
          ),
          const TextSpan(text: ' · '),
          ...(lastRun?.toMetaSpans(t) ??
              [TextSpan(text: t.boardsNoRuns, style: CatalogMetaStyle.soft)]),
        ],
      ),
      actions: [
        CatalogTextAction(
          label: t.buttonOpen,
          primary: true,
          onPressed: onOpen,
        ),
        CatalogLockButton(
          kind: CatalogLockKind.board,
          name: catalogBoardLockName(projectName, board.name),
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openBoardFormScreen(context, initial: board),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked
              ? null
              : () => confirmAndDeleteBoard(context, board),
        ),
      ],
      body: _BoardDetail(board: board, runs: viewmodel.runCountOf(board)),
    );
  }
}

class _BoardDetail extends StatelessWidget {
  const _BoardDetail({required this.board, required this.runs});

  final Board board;
  final ({int total, int failed}) runs;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (board.note.isNotEmpty) CatalogDescription(board.note),
        CatalogDetailGrid(
          entries: [
            if (board.fields.isNotEmpty)
              (
                t.boardsFieldsLabel,
                CatalogChips(
                  names: [...board.fields.map((field) => field.label)],
                ),
              ),
            if (board.actions.isNotEmpty)
              (
                t.boardsActionsLabel,
                CatalogChips(
                  names: [...board.actions.map((action) => action.label)],
                ),
              ),
            (
              t.boardsRunsLabel,
              CatalogDetailText(t.boardsRunsSummary(runs.total, runs.failed)),
            ),
          ],
        ),
      ],
    );
  }
}

extension BoardRunMeta on BoardRun {
  /// «última corrida OK hace 1 h», con el resultado en verde o en rojo.
  List<TextSpan> toMetaSpans(AppLocalizations t) => [
    TextSpan(text: t.boardsLastRun),
    const TextSpan(text: ' '),
    switch (ok) {
      true => TextSpan(text: t.boardsRunOk, style: CatalogMetaStyle.ok),
      false => TextSpan(text: t.boardsRunFailed, style: CatalogMetaStyle.error),
    },
    const TextSpan(text: ' '),
    TextSpan(text: at.toElapsed(t)),
  ];
}
