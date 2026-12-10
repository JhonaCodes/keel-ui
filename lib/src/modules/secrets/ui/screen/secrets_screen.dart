import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/secrets/model/secret.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/secrets/ui/screen/secret_form_screen.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/provider_secret_tile.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/secret_tile.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';

/// Los secrets: las claves de los proveedores LLM arriba —tienen fila aunque
/// falten— y los demás abajo. Una línea cada uno, sin expandir.
class SecretsScreen extends StatelessWidget {
  const SecretsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (lists, catalog, keep) =>
          ReactiveViewModelBuilder<SecretsViewModel, SecretsState>(
            viewmodel: SecretsService.instance.notifier,
            build: (state, viewmodel, keep) => CatalogListScaffold(
              listKey: SecretsViewModel.listKey,
              title: t.pageTitleSecrets,
              searchHint: t.secretsSearchHint,
              countLabel: t.secretsCount(
                viewmodel.visibleCount,
                viewmodel.totalCount,
                viewmodel.pendingCount,
              ),
              filters: [
                CatalogFilter(CatalogListView.all, t.catalogFilterAll),
                CatalogFilter(
                  SecretsViewModel.filterPending,
                  t.secretsFilterPending,
                ),
                CatalogFilter(
                  SecretsViewModel.filterProviders,
                  t.secretsFilterProviders,
                ),
              ],
              actions: [
                IconButton(
                  tooltip: t.tooltipRegisterNew,
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => openSecretFormScreen(context),
                ),
              ],
              child: _SecretsList(
                providers: viewmodel.visibleProviders,
                secrets: viewmodel.visibleSecrets,
                query: lists.viewOf(SecretsViewModel.listKey).query,
              ),
            ),
          ),
    );
  }
}

class _SecretsList extends StatelessWidget {
  const _SecretsList({
    required this.providers,
    required this.secrets,
    required this.query,
  });

  final List<AgentProvider> providers;
  final List<Secret> secrets;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (providers.isEmpty && secrets.isEmpty) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [
        if (providers.isNotEmpty) ...[
          CatalogGroupHeader(label: t.secretsGroupProviders),
          ...providers.map(
            (provider) => ProviderSecretTile(provider: provider),
          ),
        ],
        if (secrets.isNotEmpty) ...[
          CatalogGroupHeader(label: t.secretsGroupOthers),
          ...secrets.map((secret) => SecretTile(secret: secret)),
        ],
      ],
    );
  }
}
