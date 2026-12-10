import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/projects/ui/screen/project_form_screen.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/project_delete_dialog.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_catalog_list.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// Un proyecto en la lista de gestión: una línea con «ruta · agentes ·
/// sesiones»; abierto, su propósito, la ruta completa y lo que tiene
/// asignado.
class ProjectTile extends StatelessWidget {
  const ProjectTile({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = ProjectsService.instance.notifier;
    final locked = viewmodel.isProjectLocked(project);
    return CatalogRow(
      listKey: ProjectsCatalogList.listKey,
      id: project.id,
      name: project.toChannelName(),
      tag: project.maintained
          ? null
          : CatalogPill(label: t.projectsReadOnly, tone: .faint),
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              project.workingDirectory.toShortPath(),
              t.projectsAgents(project.profileIds.length),
              t.projectsSessions(project.sessions.length),
            ].join(' · '),
          ),
          if (viewmodel.hasRunningSession(project)) ...[
            const TextSpan(text: ' · '),
            TextSpan(text: t.projectsRunning, style: CatalogMetaStyle.accent),
          ],
        ],
      ),
      actions: [
        CatalogIconAction(
          icon: Icons.open_in_new,
          tooltip: t.buttonOpen,
          onPressed: () =>
              WorkspaceService.instance.notifier.openProject(project.id),
        ),
        CatalogLockButton(
          kind: CatalogLockKind.project,
          name: project.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openProjectFormScreen(context, initial: project),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked
              ? null
              : () => confirmAndDeleteProject(context, project),
        ),
      ],
      body: _ProjectDetail(
        project: project,
        workflows: viewmodel.workflowNamesOf(project),
      ),
    );
  }
}

class _ProjectDetail extends StatelessWidget {
  const _ProjectDetail({required this.project, required this.workflows});

  final Project project;
  final List<String> workflows;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (project.purpose.isNotEmpty) CatalogDescription(project.purpose),
        CatalogDetailGrid(
          entries: [
            (t.projectsPathLabel, CatalogCodeBlock(project.workingDirectory)),
            if (project.cloneUrl.isNotEmpty)
              (t.projectsRepoLabel, CatalogCodeBlock(project.cloneUrl)),
            if (workflows.isNotEmpty)
              (t.projectsWorkflowsLabel, CatalogChips(names: workflows)),
            if (project.ruleNames.isNotEmpty)
              (t.catalogRulesLabel, CatalogChips(names: project.ruleNames)),
            if (project.hookNames.isNotEmpty)
              (t.projectsHooksLabel, CatalogChips(names: project.hookNames)),
            if (project.knowledgeBaseNames.isNotEmpty)
              (
                t.projectsKnowledgeLabel,
                CatalogChips(names: project.knowledgeBaseNames),
              ),
          ],
        ),
      ],
    );
  }
}

extension ProjectChannelName on Project {
  /// El nombre como canal: «#keel-ui».
  String toChannelName() => '#$name';
}

extension ProjectShortPath on String {
  /// La ruta abreviada a sus dos últimas carpetas: «…/KEEL/keel-ui». Una ruta
  /// corta queda entera.
  String toShortPath() {
    final parts = split('/').where((part) => part.isNotEmpty).toList();
    return switch (parts.length) {
      <= 2 => this,
      _ => '…/${parts.sublist(parts.length - 2).join('/')}',
    };
  }
}
