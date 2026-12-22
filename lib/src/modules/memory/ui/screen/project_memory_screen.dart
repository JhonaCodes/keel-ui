import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/memory/model/project_memory.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/memory/ui/screen/memory_form_screen.dart';
import 'package:keel_ui/src/modules/memory/ui/widget/memory_kind_label.dart';
import 'package:keel_ui/src/modules/memory/ui/widget/memory_tile.dart';
import 'package:keel_ui/src/modules/memory/viewmodel/memories_viewmodel.dart';

Future<void> openProjectMemoryScreen(BuildContext context, Project project) =>
    showFormPanel<void>(context, child: ProjectMemoryScreen(project: project));

/// What a project remembers between conversations: the agents write it, the
/// person corrects it and decides what stays.
class ProjectMemoryScreen extends StatelessWidget {
  const ProjectMemoryScreen({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final listKey = MemoriesViewModel.listKeyOf(project.id);
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (lists, catalog, keep) =>
          ReactiveViewModelBuilder<MemoriesViewModel, MemoriesState>(
            viewmodel: MemoriesService.instance.notifier,
            build: (state, viewmodel, keep) {
              final visible = viewmodel.visibleOf(project.id);
              final total = viewmodel.memoriesOf(project.id).length;
              return CatalogListScaffold(
                listKey: listKey,
                title: t.memoryTitle(project.name),
                searchHint: t.memorySearchHint,
                countLabel: t.catalogCount(visible.length, total),
                filters: [
                  CatalogFilter(CatalogListView.all, t.ruleFilterAll),
                  for (final kind in MemoryKind.values)
                    CatalogFilter(kind.name, memoryKindLabel(kind, t)),
                ],
                actions: [
                  IconButton(
                    tooltip: t.memoryNewTitle,
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: () =>
                        openMemoryFormScreen(context, projectId: project.id),
                  ),
                ],
                child: switch ((total, visible)) {
                  (0, _) => CatalogEmpty(
                    title: t.memoryEmptyTitle,
                    body: t.memoryEmptyBody,
                  ),
                  (_, []) => CatalogEmpty(
                    title: t.catalogNoResultsTitle(lists.viewOf(listKey).query),
                    body: t.catalogNoResultsBody,
                  ),
                  _ => CatalogListBody(
                    children: [
                      for (final memory in visible) MemoryTile(memory: memory),
                    ],
                  ),
                },
              );
            },
          ),
    );
  }
}
