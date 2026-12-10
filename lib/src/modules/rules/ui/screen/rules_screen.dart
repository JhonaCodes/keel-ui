import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';

import 'package:keel_core/modules/rules/model/rule.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/hooks/viewmodel/hooks_viewmodel.dart';
import 'package:keel_ui/src/modules/rules/ui/screen/rule_form_screen.dart';
import 'package:keel_ui/src/modules/rules/ui/widget/rule_tile.dart';
import 'package:keel_ui/src/modules/rules/viewmodel/rules_viewmodel.dart';

/// La lista de reglas. Quién la tiene y qué hook la hace cumplir salen de
/// los agentes y los hooks, así que la lista también se rearma cuando
/// cambian ellos.
class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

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
                              RulesViewModel,
                              RulesState
                            >(
                              viewmodel: RulesService.instance.notifier,
                              build: (state, viewmodel, keep) {
                                final visible = viewmodel.visibleRules;
                                return CatalogListScaffold(
                                  listKey: RulesViewModel.listKey,
                                  title: t.pageTitleRulesRegistered,
                                  searchHint: t.ruleSearchHint,
                                  countLabel: t.catalogCount(
                                    visible.length,
                                    viewmodel.totalCount,
                                  ),
                                  filters: [
                                    CatalogFilter(
                                      CatalogListView.all,
                                      t.ruleFilterAll,
                                    ),
                                    CatalogFilter(
                                      RulesViewModel.filterWithHook,
                                      t.ruleFilterWithHook,
                                    ),
                                    CatalogFilter(
                                      RulesViewModel.filterLocked,
                                      t.ruleFilterLocked,
                                    ),
                                  ],
                                  actions: [
                                    IconButton(
                                      tooltip: t.tooltipRegisterNew,
                                      icon: const Icon(Icons.add, size: 18),
                                      onPressed: () =>
                                          openRuleFormScreen(context),
                                    ),
                                  ],
                                  child: _RulesList(
                                    visible: visible,
                                    empty: state.rules.isEmpty,
                                    query: lists
                                        .viewOf(RulesViewModel.listKey)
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

class _RulesList extends StatelessWidget {
  const _RulesList({
    required this.visible,
    required this.empty,
    required this.query,
  });

  final List<Rule> visible;
  final bool empty;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (empty) {
      return CatalogEmpty(
        title: t.messageNoRulesRegistered,
        body: t.ruleEmptyBody,
      );
    }
    if (visible.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [...visible.map((rule) => RuleTile(rule: rule))],
    );
  }
}
