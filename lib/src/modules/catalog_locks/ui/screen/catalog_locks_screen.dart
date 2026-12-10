import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

Future<void> openCatalogLocksPanel(BuildContext context) {
  return showFormPanel<void>(context, child: const CatalogLocksScreen());
}

/// Todo lo que está bloqueado, junto y en un solo lugar, agrupado por tipo.
///
/// Un candado se pone desde el ítem —el botón de su fila— y hasta acá esa era
/// también la única forma de sacarlo: para acordarte de qué protegiste
/// tenías que recorrer skills, reglas, tools, agentes, workflows, proyectos,
/// hooks, MCPs, tableros, secrets y bases una por una. Con doce catálogos,
/// eso no es una lista: es una búsqueda.
///
/// Lo que muestra es exactamente lo que ve un agente cuando llama
/// `list_locked_items` — la misma data, sin una copia aparte.
class CatalogLocksScreen extends StatelessWidget {
  const CatalogLocksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (lists, catalog, keep) =>
          ReactiveViewModelBuilder<CatalogLocksViewModel, CatalogLocksState>(
            viewmodel: CatalogLocksService.instance.notifier,
            build: (state, viewmodel, keep) => CatalogListScaffold(
              listKey: CatalogLocksViewModel.listKey,
              title: t.pageTitleLockedElements,
              searchHint: t.locksSearchHint,
              countLabel: t.catalogCount(
                viewmodel.visibleCount,
                viewmodel.totalCount,
              ),
              filters: [
                CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                ...viewmodel.lockedKinds.map(
                  (kind) => CatalogFilter(kind.alias, kind.toPluralLabel(t)),
                ),
                CatalogFilter(
                  CatalogLocksViewModel.filterSystem,
                  t.locksFilterSystem,
                ),
              ],
              child: _LocksList(
                groups: viewmodel.visibleLocksByKind,
                showsSystem: viewmodel.showsSystem,
                userLockCount: viewmodel.userLocks.length,
                query: lists.viewOf(CatalogLocksViewModel.listKey).query,
              ),
            ),
          ),
    );
  }
}

class _LocksList extends StatelessWidget {
  const _LocksList({
    required this.groups,
    required this.showsSystem,
    required this.userLockCount,
    required this.query,
  });

  final Map<CatalogLockKind, List<CatalogLock>> groups;
  final bool showsSystem;
  final int userLockCount;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogListBody(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: CatalogDetailText(t.locksIntro(userLockCount), soft: true),
        ),
        ...groups.entries.map(
          (group) => _LockGroup(kind: group.key, locks: group.value),
        ),
        if (showsSystem) const _SystemGroup(),
        if (groups.isEmpty && !showsSystem)
          CatalogEmpty(
            title: t.catalogNoResultsTitle(query),
            body: t.catalogNoResultsBody,
          ),
      ],
    );
  }
}

/// Los candados de un tipo, con su título y el conteo.
class _LockGroup extends StatelessWidget {
  const _LockGroup({required this.kind, required this.locks});

  final CatalogLockKind kind;
  final List<CatalogLock> locks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        CatalogGroupHeader(
          label: t.locksGroup(kind.toPluralLabel(t), locks.length),
        ),
        ...locks.map((lock) => _LockTile(lock: lock)),
      ],
    );
  }
}

class _LockTile extends StatelessWidget {
  const _LockTile({required this.lock});

  final CatalogLock lock;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogRow(
      listKey: CatalogLocksViewModel.listKey,
      id: lock.key,
      name: lock.name,
      leading: _KindIcon(kind: lock.kind),
      meta: TextSpan(text: t.locksLockedAgo(lock.createdAt.toElapsed(t))),
      actions: [
        CatalogTextAction(
          label: t.catalogUnlock,
          onPressed: () => CatalogLocksService.instance.notifier.setLocked(
            lock.kind,
            lock.name,
            locked: false,
          ),
        ),
      ],
    );
  }
}

/// El registro de candados: del sistema, fijo, sin botón.
class _SystemGroup extends StatelessWidget {
  const _SystemGroup();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        CatalogGroupHeader(label: t.locksFilterSystem),
        CatalogRow(
          listKey: CatalogLocksViewModel.listKey,
          id: kCatalogLockRegistryName,
          name: CatalogLockKind.lockRegistry.toPluralLabel(t),
          leading: const _KindIcon(kind: CatalogLockKind.lockRegistry),
          meta: TextSpan(text: t.locksSystemMeta),
        ),
      ],
    );
  }
}

class _KindIcon extends StatelessWidget {
  const _KindIcon({required this.kind});

  final CatalogLockKind kind;

  @override
  Widget build(BuildContext context) =>
      Icon(kind.toIcon(), size: 14, color: AppColors.inkFaint);
}

extension CatalogLockKindPresentation on CatalogLockKind {
  /// El nombre del tipo como título de grupo y ficha de filtro.
  String toPluralLabel(AppLocalizations t) => switch (this) {
    CatalogLockKind.skill => t.locksKindSkill,
    CatalogLockKind.rule => t.locksKindRule,
    CatalogLockKind.tool => t.locksKindTool,
    CatalogLockKind.agent => t.locksKindAgent,
    CatalogLockKind.workflow => t.locksKindWorkflow,
    CatalogLockKind.project => t.locksKindProject,
    CatalogLockKind.hook => t.locksKindHook,
    CatalogLockKind.mcpServer => t.locksKindMcpServer,
    CatalogLockKind.knowledgeBase => t.locksKindKnowledgeBase,
    CatalogLockKind.board => t.locksKindBoard,
    CatalogLockKind.secret => t.locksKindSecret,
    CatalogLockKind.lockRegistry => t.locksKindRegistry,
  };

  IconData toIcon() => switch (this) {
    CatalogLockKind.skill => Icons.auto_awesome_outlined,
    CatalogLockKind.rule => Icons.gavel_outlined,
    CatalogLockKind.tool => Icons.build_outlined,
    CatalogLockKind.agent => Icons.person_outline,
    CatalogLockKind.workflow => Icons.account_tree_outlined,
    CatalogLockKind.project => Icons.folder_outlined,
    CatalogLockKind.hook => Icons.link,
    CatalogLockKind.mcpServer => Icons.extension_outlined,
    CatalogLockKind.knowledgeBase => Icons.menu_book_outlined,
    CatalogLockKind.board => Icons.dashboard_outlined,
    CatalogLockKind.secret => Icons.key_outlined,
    CatalogLockKind.lockRegistry => Icons.shield_outlined,
  };
}
