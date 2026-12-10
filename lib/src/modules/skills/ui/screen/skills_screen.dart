import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';

import 'package:keel_core/modules/skills/model/skill.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/catalog_bundle/catalog_bundle.dart';
import 'package:keel_ui/src/integrations/prompt_insights/prompt_insights.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/skills/ui/screen/skill_form_screen.dart';
import 'package:keel_ui/src/modules/skills/ui/widget/skill_tile.dart';
import 'package:keel_ui/src/modules/skills/viewmodel/skills_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';

/// La lista de skills. Quién usa cada una sale de los agentes y los
/// workflows, así que la lista también se rearma cuando cambian ellos.
class SkillsScreen extends StatelessWidget {
  const SkillsScreen({super.key});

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
                      ReactiveViewModelBuilder<
                        WorkflowsViewModel,
                        WorkflowsState
                      >(
                        viewmodel: WorkflowsService.instance.notifier,
                        build: (workflowsState, workflows, keep) =>
                            ReactiveViewModelBuilder<
                              SkillsViewModel,
                              SkillsState
                            >(
                              viewmodel: SkillsService.instance.notifier,
                              build: (state, viewmodel, keep) {
                                final visible = viewmodel.visibleSkills;
                                return CatalogListScaffold(
                                  listKey: SkillsViewModel.listKey,
                                  title: t.pageTitleSkillsRegistered,
                                  searchHint: t.skillSearchHint,
                                  countLabel: t.catalogCount(
                                    visible.length,
                                    viewmodel.totalCount,
                                  ),
                                  filters: [
                                    CatalogFilter(
                                      CatalogListView.all,
                                      t.skillFilterAll,
                                    ),
                                    CatalogFilter(
                                      SkillsViewModel.filterGlobal,
                                      t.skillFilterGlobal,
                                    ),
                                    CatalogFilter(
                                      SkillsViewModel.filterUnused,
                                      t.skillFilterUnused,
                                    ),
                                    CatalogFilter(
                                      SkillsViewModel.filterLocked,
                                      t.skillFilterLocked,
                                    ),
                                  ],
                                  actions: const [
                                    _ImportSkillAction(),
                                    _NewSkillAction(),
                                  ],
                                  child: Column(
                                    crossAxisAlignment: .stretch,
                                    children: [
                                      const _SuggestionsBand(),
                                      Expanded(
                                        child: _SkillsList(
                                          visible: visible,
                                          empty: state.skills.isEmpty,
                                          query: lists
                                              .viewOf(SkillsViewModel.listKey)
                                              .query,
                                        ),
                                      ),
                                    ],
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

class _ImportSkillAction extends StatelessWidget {
  const _ImportSkillAction();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).tooltipImportPackage,
    icon: const Icon(Icons.inbox_outlined, size: 18),
    onPressed: () => openBundleImportPanel(context),
  );
}

class _NewSkillAction extends StatelessWidget {
  const _NewSkillAction();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).tooltipRegisterNew,
    icon: const Icon(Icons.add, size: 18),
    onPressed: () => openSkillFormScreen(context),
  );
}

class _SkillsList extends StatelessWidget {
  const _SkillsList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<Skill> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoSkillsRegistered,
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
      children: [...visible.map((skill) => SkillTile(skill: skill))],
    );
  }
}

/// Deterministic "you keep asking for this" suggestions — creating one
/// opens the skill form prefilled as GLOBAL with the samples as a draft.
class _SuggestionsBand extends StatelessWidget {
  const _SuggestionsBand();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<
      PromptInsightsViewModel,
      PromptInsightsState
    >(
      viewmodel: PromptInsightsService.instance.notifier,
      build: (state, viewmodel, keep) {
        final pending = state.pending;
        if (pending.isEmpty) return const SizedBox.shrink();
        return Container(
          color: AppColors.raise,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                t.suggestionIntro,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: .w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              ...pending
                  .take(3)
                  .map((suggestion) => _SuggestionRow(suggestion: suggestion)),
            ],
          ),
        );
      },
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion});

  final SkillSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = PromptInsightsService.instance.notifier;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              suggestion.toPreview(),
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(color: AppColors.inkSoft, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () {
              viewmodel.resolveSuggestion(suggestion.id, dismissed: false);
              openSkillFormScreen(
                context,
                draftGlobal: true,
                draftContent: suggestion.toDraftContent(t),
              );
            },
            child: Text(t.buttonCreateSkill),
          ),
          IconButton(
            tooltip: t.tooltipDismiss,
            icon: const Icon(Icons.close, size: 16),
            onPressed: () =>
                viewmodel.resolveSuggestion(suggestion.id, dismissed: true),
          ),
        ],
      ),
    );
  }
}

extension SkillSuggestionDraft on SkillSuggestion {
  /// «3× · "la primera muestra"», para la fila de la banda.
  String toPreview() => '$occurrences× · "${sampleTexts.firstOrNull ?? ''}"';

  /// El borrador con que se abre el formulario: encabezado, las muestras
  /// como viñetas y el pie.
  String toDraftContent(AppLocalizations t) =>
      '${t.suggestionDraftHeader(occurrences)}'
      '${sampleTexts.map((text) => '- $text').join('\n')}\n\n'
      '${t.suggestionDraftFooter}';
}
