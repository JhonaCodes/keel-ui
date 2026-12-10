import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/integrations/mcp_catalog/mcp_catalog.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_server_config.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/screen/mcp_config_import_screen.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/screen/mcp_server_form_screen.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/widget/catalog_entry_card.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/widget/installed_integration_card.dart';
import 'package:keel_ui/src/modules/mcp_servers/viewmodel/mcp_servers_viewmodel.dart';

/// El catálogo de integraciones: las instaladas arriba, con su punto de
/// estado, y las fichas disponibles abajo, agrupadas por para-qué-sirven.
class McpServersScreen extends StatelessWidget {
  const McpServersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (lists, catalog, keep) =>
          ReactiveViewModelBuilder<McpServersViewModel, McpServersState>(
            viewmodel: McpServersService.instance.notifier,
            build: (state, viewmodel, keep) => CatalogListScaffold(
              listKey: McpServersViewModel.listKey,
              title: t.pageTitleIntegrations,
              searchHint: t.mcpSearchHint,
              countLabel: t.catalogCount(
                viewmodel.visibleCount,
                viewmodel.totalCount,
              ),
              filters: [
                CatalogFilter(CatalogListView.all, t.mcpFilterAll),
                CatalogFilter(
                  McpServersViewModel.filterInstalled,
                  t.mcpFilterInstalled,
                ),
                CatalogFilter(
                  McpServersViewModel.filterAvailable,
                  t.mcpFilterAvailable,
                ),
                CatalogFilter(
                  McpServersViewModel.filterFailing,
                  t.mcpFilterFailing,
                ),
              ],
              actions: [
                Tooltip(
                  message: t.mcpCatalogDisclaimer,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.info_outline,
                      size: 18,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: t.mcpPasteConfig,
                  icon: const Icon(Icons.content_paste_outlined, size: 18),
                  onPressed: () => openMcpConfigImportScreen(context),
                ),
                IconButton(
                  tooltip: t.mcpRegisterByHand,
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => openMcpServerFormScreen(context),
                ),
              ],
              child: _IntegrationsList(
                servers: viewmodel.visibleServers,
                catalog: viewmodel.visibleCatalog,
                nothingInstalled: viewmodel.showsNothingInstalled,
                query: lists.viewOf(McpServersViewModel.listKey).query,
              ),
            ),
          ),
    );
  }
}

class _IntegrationsList extends StatelessWidget {
  const _IntegrationsList({
    required this.servers,
    required this.catalog,
    required this.nothingInstalled,
    required this.query,
  });

  final List<McpServerConfig> servers;
  final Map<McpCatalogCategory, List<McpCatalogEntry>> catalog;
  final bool nothingInstalled;
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (servers.isEmpty && catalog.isEmpty && !nothingInstalled) {
      return CatalogEmpty(
        title: t.catalogNoResultsTitle(query),
        body: t.catalogNoResultsBody,
      );
    }
    return CatalogListBody(
      children: [
        if (servers.isNotEmpty) ...[
          CatalogGroupHeader(label: t.mcpGroupInstalled(servers.length)),
          ...servers.map((server) => InstalledIntegrationCard(server: server)),
        ],
        if (nothingInstalled) const _NothingInstalled(),
        ...catalog.entries.map(
          (group) => _CatalogGroup(category: group.key, entries: group.value),
        ),
      ],
    );
  }
}

/// Las fichas disponibles de una categoría, con su título.
class _CatalogGroup extends StatelessWidget {
  const _CatalogGroup({required this.category, required this.entries});

  final McpCatalogCategory category;
  final List<McpCatalogEntry> entries;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        CatalogGroupHeader(label: t.mcpGroupAvailable(category.toLabel(t))),
        ...entries.map((entry) => CatalogEntryCard(entry: entry)),
      ],
    );
  }
}

class _NothingInstalled extends StatelessWidget {
  const _NothingInstalled();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
    child: CatalogDetailText(
      AppLocalizations.of(context).mcpNothingInstalled,
      soft: true,
    ),
  );
}
