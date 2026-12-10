import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/requirements/model/internal_requirement.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/modules/requirements/ui/screen/requirement_form_screen.dart';
import 'package:keel_ui/src/modules/requirements/viewmodel/requirements_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// Todos los requerimientos, incluidos los cerrados.
///
/// El sidebar muestra los que siguen abiertos porque es la columna de lo que
/// está pasando. Acá está la historia entera, que es lo que se consulta
/// cuando alguien pregunta "¿esto no lo habíamos pedido ya?". Arranca en los
/// abiertos; los filtros llevan al resto.
class RequirementsScreen extends StatelessWidget {
  const RequirementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (lists, catalog, keep) =>
          ReactiveViewModelBuilder<RequirementsViewModel, RequirementsState>(
            viewmodel: RequirementsService.instance.notifier,
            build: (state, viewmodel, keep) {
              final visible = viewmodel.visibleRequirements;
              return CatalogListScaffold(
                listKey: RequirementsViewModel.listKey,
                title: t.pageTitleInternalRequirements,
                searchHint: t.requirementsSearchHint,
                countLabel: t.catalogCount(
                  visible.length,
                  viewmodel.totalCount,
                ),
                filters: [
                  CatalogFilter(CatalogListView.all, t.requirementsFilterOpen),
                  CatalogFilter(
                    RequirementsViewModel.filterAnswered,
                    t.requirementsFilterAnswered,
                  ),
                  CatalogFilter(
                    RequirementsViewModel.filterClosed,
                    t.requirementsFilterClosed,
                  ),
                  CatalogFilter(
                    RequirementsViewModel.filterEverything,
                    t.catalogFilterAll,
                  ),
                ],
                actions: [
                  IconButton(
                    tooltip: t.pageTitleOpenRequirement,
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: () => openRequirementFormPanel(context),
                  ),
                ],
                child: _RequirementsList(
                  visible: visible,
                  empty: state.requirements.isEmpty,
                  query: lists.viewOf(RequirementsViewModel.listKey).query,
                ),
              );
            },
          ),
    );
  }
}

class _RequirementsList extends StatelessWidget {
  const _RequirementsList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<InternalRequirement> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.requirementsEmptyTitle,
        body: t.sidebarRequirementsEmpty,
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
        ...visible.map(
          (requirement) => _RequirementTile(requirement: requirement),
        ),
      ],
    );
  }
}

/// Un requerimiento en una línea: quién pide → a quién, con su estado como
/// pastilla, y «código · título · cuándo se movió».
class _RequirementTile extends StatelessWidget {
  const _RequirementTile({required this.requirement});

  final InternalRequirement requirement;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = RequirementsService.instance.notifier;
    final from = viewmodel
        .projectNameOf(requirement.fromProjectId)
        .toProjectChannel(t);
    final to = viewmodel
        .projectNameOf(requirement.toProjectId)
        .toProjectChannel(t);
    return CatalogRow(
      listKey: RequirementsViewModel.listKey,
      id: requirement.id,
      name: t.requirementsRoute(from, to),
      tag: CatalogPill(
        label: requirement.status.toLabel(t),
        tone: requirement.status.toTone(),
      ),
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              requirement.code,
              requirement.title,
              requirement.updatedAt.toElapsed(t),
            ].join(' · '),
          ),
          if (requirement.blocking) ...[
            const TextSpan(text: ' · '),
            TextSpan(
              text: t.labelBlockingRequester,
              style: CatalogMetaStyle.accent,
            ),
          ],
        ],
      ),
      body: _RequirementDetail(requirement: requirement, from: from, to: to),
    );
  }
}

class _RequirementDetail extends StatelessWidget {
  const _RequirementDetail({
    required this.requirement,
    required this.from,
    required this.to,
  });

  final InternalRequirement requirement;
  final String from;
  final String to;

  void _openThread(BuildContext context) {
    Navigator.of(context).pop();
    WorkspaceService.instance.notifier.openRequirement(requirement.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (requirement.need.isNotEmpty) CatalogDescription(requirement.need),
        CatalogDetailGrid(
          entries: [
            (t.requirementsFromLabel, CatalogDetailText(from)),
            (t.requirementsToLabel, CatalogDetailText(to)),
            if (requirement.context.isNotEmpty)
              (
                t.requirementsContextLabel,
                CatalogDetailText(requirement.context, soft: true),
              ),
            (
              t.requirementsThreadLabel,
              CatalogDetailText(requirement.toThreadSummary(t)),
            ),
            ?switch (requirement.taskPath) {
              final String path => (
                t.requirementsTaskLabel,
                CatalogDetailText(path),
              ),
              null => null,
            },
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: .centerLeft,
          child: CatalogTextAction(
            label: t.requirementsOpenThread,
            onPressed: () => _openThread(context),
          ),
        ),
      ],
    );
  }
}

extension RequirementProjectChannel on String? {
  /// «#con-app», o «(proyecto eliminado)» si ya no existe.
  String toProjectChannel(AppLocalizations t) => switch (this) {
    final String name => '#$name',
    null => t.requirementsDeletedProject,
  };
}

extension RequirementStatusPresentation on RequirementStatus {
  String toLabel(AppLocalizations t) => switch (this) {
    RequirementStatus.abierto => t.requirementsStatusOpen,
    RequirementStatus.tomado => t.requirementsStatusTaken,
    RequirementStatus.enCurso => t.requirementsStatusInProgress,
    RequirementStatus.respondido => t.requirementsStatusAnswered,
    RequirementStatus.cerrado => t.requirementsStatusClosed,
    RequirementStatus.cancelado => t.requirementsStatusCancelled,
    RequirementStatus.externo => t.requirementsStatusExternal,
  };

  CatalogTone toTone() => switch (this) {
    RequirementStatus.abierto ||
    RequirementStatus.tomado ||
    RequirementStatus.enCurso => .brass,
    RequirementStatus.respondido => .green,
    RequirementStatus.cerrado || RequirementStatus.cancelado => .faint,
    RequirementStatus.externo => .red,
  };
}

extension RequirementThreadSummary on InternalRequirement {
  /// «3 mensajes · el último hace 5 h», o «sin mensajes todavía».
  String toThreadSummary(AppLocalizations t) => switch (thread.lastOrNull) {
    null => t.requirementsNoThread,
    final last => t.requirementsThreadSummary(
      thread.length,
      last.createdAt.toElapsed(t),
    ),
  };
}
