import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';

import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/projects/ui/screen/project_form_screen.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/project_tile.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_catalog_list.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

/// La gestión de proyectos: una línea por proyecto, con buscador y filtros.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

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
                ReactiveViewModelBuilder<ProjectsViewModel, ProjectsState>(
                  viewmodel: ProjectsService.instance.notifier,
                  build: (state, viewmodel, keep) {
                    final visible = viewmodel.visibleProjects;
                    return CatalogListScaffold(
                      listKey: ProjectsCatalogList.listKey,
                      title: t.pageTitleProjects,
                      searchHint: t.projectsSearchHint,
                      countLabel: t.catalogCount(
                        visible.length,
                        viewmodel.totalCount,
                      ),
                      filters: [
                        CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                        CatalogFilter(
                          ProjectsCatalogList.filterRunning,
                          t.projectsFilterRunning,
                        ),
                        CatalogFilter(
                          ProjectsCatalogList.filterLocked,
                          t.catalogFilterLocked,
                        ),
                      ],
                      actions: [
                        IconButton(
                          tooltip: t.tooltipRegisterNew,
                          icon: const Icon(Icons.add, size: 18),
                          onPressed: () => openProjectFormScreen(context),
                        ),
                      ],
                      child: _ProjectsList(
                        visible: visible,
                        empty: state.projects.isEmpty,
                        query: lists.viewOf(ProjectsCatalogList.listKey).query,
                      ),
                    );
                  },
                ),
          ),
    );
  }
}

class _ProjectsList extends StatelessWidget {
  const _ProjectsList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<Project> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoProjectsRegistered,
        body: t.projectsEmptyBody,
      );
    }
    if (visible.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [...visible.map((project) => ProjectTile(project: project))],
    );
  }
}
