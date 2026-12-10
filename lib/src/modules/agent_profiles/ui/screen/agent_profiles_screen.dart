import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/catalog_bundle/catalog_bundle.dart';
import 'package:keel_ui/src/modules/agent_profiles/ui/screen/agent_profile_form_screen.dart';
import 'package:keel_ui/src/modules/agent_profiles/ui/widget/agent_profile_tile.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';

class AgentProfilesScreen extends StatelessWidget {
  const AgentProfilesScreen({super.key});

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
                  build: (state, viewmodel, keep) {
                    final visible = viewmodel.visibleProfiles;
                    return CatalogListScaffold(
                      listKey: AgentProfilesViewModel.listKey,
                      title: t.pageTitleAgentsRegistered,
                      searchHint: t.agentSearchHint,
                      countLabel: t.catalogCount(
                        visible.length,
                        viewmodel.totalCount,
                      ),
                      filters: [
                        CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                        CatalogFilter(
                          AgentProfilesViewModel.filterE2e,
                          t.catalogFilterE2e,
                        ),
                        CatalogFilter(
                          AgentProfilesViewModel.filterLocked,
                          t.catalogFilterLocked,
                        ),
                      ],
                      actions: [
                        IconButton(
                          tooltip: t.tooltipImportPackage,
                          icon: const Icon(Icons.inbox_outlined, size: 18),
                          onPressed: () => openBundleImportPanel(context),
                        ),
                        IconButton(
                          tooltip: t.tooltipRegisterNew,
                          icon: const Icon(Icons.add, size: 18),
                          onPressed: () => openAgentProfileFormScreen(context),
                        ),
                      ],
                      child: _AgentProfilesList(
                        visible: visible,
                        empty: viewmodel.totalCount == 0,
                        query: lists
                            .viewOf(AgentProfilesViewModel.listKey)
                            .query,
                      ),
                    );
                  },
                ),
          ),
    );
  }
}

class _AgentProfilesList extends StatelessWidget {
  const _AgentProfilesList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<AgentProfile> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoAgentsRegistered,
        body: t.catalogEmptyBody,
      );
    }
    if (visible.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [
        ...visible.map((profile) => AgentProfileTile(profile: profile)),
      ],
    );
  }
}
