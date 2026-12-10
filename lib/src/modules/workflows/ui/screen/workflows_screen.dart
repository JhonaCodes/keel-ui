import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/catalog_bundle/catalog_bundle.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/ui/screen/workflow_form_screen.dart';
import 'package:keel_ui/src/modules/workflows/ui/widget/workflow_tile.dart';

class WorkflowsScreen extends StatelessWidget {
  const WorkflowsScreen({super.key});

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
                ReactiveViewModelBuilder<WorkflowsViewModel, WorkflowsState>(
                  viewmodel: WorkflowsService.instance.notifier,
                  build: (state, viewmodel, keep) {
                    final visible = viewmodel.visibleWorkflows;
                    return CatalogListScaffold(
                      listKey: WorkflowsViewModel.listKey,
                      title: t.pageTitleRegisteredWorkflows,
                      searchHint: t.catalogSearchWorkflows,
                      countLabel: t.catalogCount(
                        visible.length,
                        viewmodel.totalCount,
                      ),
                      filters: [
                        CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                        CatalogFilter(
                          WorkflowsViewModel.filterE2e,
                          t.catalogFilterE2e,
                        ),
                        CatalogFilter(
                          WorkflowsViewModel.filterLocked,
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
                          onPressed: () => openWorkflowFormScreen(context),
                        ),
                      ],
                      child: _WorkflowsList(
                        visible: visible,
                        empty: state.workflows.isEmpty,
                        query: lists.viewOf(WorkflowsViewModel.listKey).query,
                      ),
                    );
                  },
                ),
          ),
    );
  }
}

class _WorkflowsList extends StatelessWidget {
  const _WorkflowsList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<Workflow> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoWorkflowsRegistered,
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
        ...visible.map((workflow) => WorkflowTile(workflow: workflow)),
      ],
    );
  }
}
