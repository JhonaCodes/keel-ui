import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';

import 'package:keel_core/modules/tools/model/tool.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/hooks/viewmodel/hooks_viewmodel.dart';
import 'package:keel_ui/src/modules/tools/ui/screen/tool_form_screen.dart';
import 'package:keel_ui/src/modules/tools/ui/screen/tool_suggestions_screen.dart';
import 'package:keel_ui/src/modules/tools/ui/widget/tool_tile.dart';
import 'package:keel_ui/src/modules/tools/viewmodel/tools_viewmodel.dart';

/// La lista de tools. Quién usa cada una sale de los agentes y los hooks,
/// así que la lista también se rearma cuando cambian ellos.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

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
                ReactiveViewModelBuilder<
                  AgentProfilesViewModel,
                  AgentProfilesState
                >(
                  viewmodel: AgentProfilesService.instance.notifier,
                  build: (profiles, agents, keep) =>
                      ReactiveViewModelBuilder<HooksViewModel, HooksState>(
                        viewmodel: HooksService.instance.notifier,
                        build: (hooksState, hooks, keep) =>
                            ReactiveViewModelBuilder<
                              ToolsViewModel,
                              ToolsState
                            >(
                              viewmodel: ToolsService.instance.notifier,
                              build: (state, viewmodel, keep) {
                                final visible = viewmodel.visibleTools;
                                return CatalogListScaffold(
                                  listKey: ToolsViewModel.listKey,
                                  title: t.pageTitleTools,
                                  searchHint: t.toolSearchHint,
                                  countLabel: t.catalogCount(
                                    visible.length,
                                    viewmodel.totalCount,
                                  ),
                                  filters: [
                                    CatalogFilter(
                                      CatalogListView.all,
                                      t.toolFilterAll,
                                    ),
                                    ...ToolRuntime.values.map(
                                      (runtime) => CatalogFilter(
                                        runtime.alias,
                                        runtime.label,
                                      ),
                                    ),
                                    CatalogFilter(
                                      ToolsViewModel.filterLocked,
                                      t.toolFilterLocked,
                                    ),
                                  ],
                                  actions: [
                                    IconButton(
                                      tooltip: t.toolSuggestionsTitle,
                                      icon: const Icon(
                                        Icons.lightbulb_outline,
                                        size: 18,
                                      ),
                                      onPressed: () =>
                                          openToolSuggestionsScreen(context),
                                    ),
                                    IconButton(
                                      tooltip: t.tooltipRegisterNew,
                                      icon: const Icon(Icons.add, size: 18),
                                      onPressed: () =>
                                          openToolFormScreen(context),
                                    ),
                                  ],
                                  child: _ToolsList(
                                    visible: visible,
                                    empty: state.tools.isEmpty,
                                    query: lists
                                        .viewOf(ToolsViewModel.listKey)
                                        .query,
                                  ),
                                );
                              },
                            ),
                      ),
                ),
          ),
    );
  }
}

class _ToolsList extends StatelessWidget {
  const _ToolsList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<Tool> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoToolsRegistered,
        body: t.toolEmptyBody,
      );
    }
    if (visible.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [...visible.map((tool) => ToolTile(tool: tool))],
    );
  }
}
