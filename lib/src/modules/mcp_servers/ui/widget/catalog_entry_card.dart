import 'package:flutter/material.dart';

import 'package:keel_core/integrations/mcp_catalog/mcp_catalog.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/screen/mcp_server_form_screen.dart';
import 'package:keel_ui/src/modules/mcp_servers/viewmodel/mcp_servers_viewmodel.dart';

/// Una ficha del catálogo, todavía sin instalar, en una línea: para qué
/// sirve, el transporte y si pide credencial, con «Instalar» al frente.
///
/// Transporte y credencial son las dos cosas que deciden si vale la pena
/// instalarla ahora: un servidor que pide un token que no tenés a mano es
/// para otro momento. Abierta, la configuración exacta y su documentación.
class CatalogEntryCard extends StatelessWidget {
  const CatalogEntryCard({super.key, required this.entry});

  final McpCatalogEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogRow(
      listKey: McpServersViewModel.listKey,
      id: entry.id,
      name: entry.name,
      meta: TextSpan(
        text: [
          entry.tagline,
          entry.transport.alias,
          entry.auth.toLabel(t),
        ].join(' · '),
      ),
      actions: [
        CatalogTextAction(
          label: t.buttonInstall,
          primary: true,
          onPressed: () => openMcpServerFormScreen(context, fromCatalog: entry),
        ),
      ],
      body: _CatalogEntryDetail(entry: entry),
    );
  }
}

class _CatalogEntryDetail extends StatelessWidget {
  const _CatalogEntryDetail({required this.entry});

  final McpCatalogEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (entry.note.isNotEmpty) CatalogDescription(entry.note),
        CatalogDetailGrid(
          entries: [
            (t.mcpConfigLabel, CatalogCodeBlock(entry.detail)),
            if (entry.credentials.isNotEmpty)
              (t.mcpCredentialsLabel, CatalogChips(names: entry.secretNames)),
            (t.mcpDocsLabel, CatalogCodeBlock(entry.docsUrl)),
          ],
        ),
      ],
    );
  }
}

extension McpCatalogAuthLabel on McpCatalogAuth {
  String toLabel(AppLocalizations t) => switch (this) {
    McpCatalogAuth.ninguna => t.mcpAuthNone,
    McpCatalogAuth.token => t.mcpAuthToken,
    McpCatalogAuth.oauth => t.mcpAuthOauth,
    McpCatalogAuth.archivo => t.mcpAuthFile,
  };
}

extension McpCatalogCategoryLabel on McpCatalogCategory {
  String toLabel(AppLocalizations t) => switch (this) {
    McpCatalogCategory.trabajo => t.mcpCategoryWork,
    McpCatalogCategory.datos => t.mcpCategoryData,
    McpCatalogCategory.codigo => t.mcpCategoryCode,
    McpCatalogCategory.navegador => t.mcpCategoryBrowser,
  };
}
