import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/hooks/model/hook.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/hooks/ui/screen/hook_form_screen.dart';
import 'package:keel_ui/src/modules/hooks/ui/screen/hook_import_screen.dart';
import 'package:keel_ui/src/modules/hooks/ui/widget/hook_tile.dart';
import 'package:keel_ui/src/modules/hooks/viewmodel/hooks_viewmodel.dart';

/// La lista de hooks. A cuántos agentes está asignado cada uno sale de los
/// perfiles, así que la lista también se rearma cuando cambian ellos.
class HooksScreen extends StatelessWidget {
  const HooksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (lists, catalog, keep) =>
          ReactiveViewModelBuilder<AgentProfilesViewModel, AgentProfilesState>(
            viewmodel: AgentProfilesService.instance.notifier,
            build: (profiles, agents, keep) =>
                ReactiveViewModelBuilder<HooksViewModel, HooksState>(
                  viewmodel: HooksService.instance.notifier,
                  build: (state, viewmodel, keep) {
                    final visible = viewmodel.visibleHooks;
                    return CatalogListScaffold(
                      listKey: HooksViewModel.listKey,
                      title: t.pageTitleHooksRegistered,
                      searchHint: t.hookSearchHint,
                      countLabel: t.catalogCount(
                        visible.length,
                        viewmodel.totalCount,
                      ),
                      filters: [
                        CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                        CatalogFilter(
                          HooksViewModel.filterActive,
                          t.hookFilterActive,
                        ),
                        CatalogFilter(
                          HooksViewModel.filterPaused,
                          t.hookFilterPaused,
                        ),
                        CatalogFilter(
                          HooksViewModel.filterGlobal,
                          t.hookFilterGlobal,
                        ),
                      ],
                      actions: [
                        IconButton(
                          tooltip: t.pageTitleImportHooks,
                          icon: const Icon(Icons.download_outlined, size: 18),
                          onPressed: () => openHookImportScreen(context),
                        ),
                        IconButton(
                          tooltip: t.tooltipRegisterNew,
                          icon: const Icon(Icons.add, size: 18),
                          onPressed: () => openHookFormScreen(context),
                        ),
                      ],
                      child: _HooksList(
                        visible: visible,
                        empty: state.hooks.isEmpty,
                        query: lists.viewOf(HooksViewModel.listKey).query,
                      ),
                    );
                  },
                ),
          ),
    );
  }
}

class _HooksList extends StatelessWidget {
  const _HooksList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<Hook> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // La lista vacía explica qué es un hook y en qué se diferencia de una
    // regla: es justo la confusión que hace que uno escriba una regla
    // esperando que se cumpla sola.
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoHooksRegistered,
        body: t.messageNoHooksDescription,
      );
    }
    if (visible.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [...visible.map((hook) => HookTile(hook: hook))],
    );
  }
}
