import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_probe_result.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_server_config.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/screen/mcp_server_form_screen.dart';
import 'package:keel_ui/src/modules/mcp_servers/viewmodel/mcp_servers_viewmodel.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/pending_secrets_badge.dart';

/// Una integración registrada, en una línea: punto de estado, «transporte ·
/// destino · agentes · cómo respondió». Abierta, cómo se conecta, qué
/// contestó, quién la usa y qué credenciales pide.
///
/// Quién la usa es el dato que la vuelve accionable: un MCP registrado y
/// asignado a nadie no le llega a ningún turno.
class InstalledIntegrationCard extends StatelessWidget {
  const InstalledIntegrationCard({super.key, required this.server});

  final McpServerConfig server;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.labelDeleteIntegration,
      body: t.messageDeleteIntegrationBody(server.name),
      destructive: true,
    );
    if (confirmed) {
      McpServersService.instance.notifier.deleteServer(server.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = McpServersService.instance.notifier;
    final locked = viewmodel.isLocked(server);
    final probing = viewmodel.isProbing(server);
    final probe = viewmodel.probeOf(server);
    final users = viewmodel.usersOf(server);
    return CatalogRow(
      listKey: McpServersViewModel.listKey,
      id: server.id,
      name: server.name,
      leading: CatalogStatusDot(tone: probing ? .brass : probe.toTone()),
      tag: server.secretNames.isEmpty
          ? null
          : PendingSecretsBadge(secretNames: server.secretNames),
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              server.transport.alias,
              server.toShortDetail(),
              t.mcpUsers(users.length),
            ].join(' · '),
          ),
          const TextSpan(text: ' · '),
          TextSpan(
            text: probing ? t.mcpProbing : probe.toStatusLabel(t),
            style: probing ? CatalogMetaStyle.soft : probe.toMetaStyle(),
          ),
        ],
      ),
      actions: [
        CatalogTextAction(
          label: t.buttonTest,
          onPressed: probing || locked
              ? null
              : () => viewmodel.probeServer(server.id),
        ),
        CatalogLockButton(
          kind: CatalogLockKind.mcpServer,
          name: server.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openMcpServerFormScreen(context, initial: server),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _InstalledIntegrationDetail(
        server: server,
        probe: probe,
        probing: probing,
        users: users,
      ),
    );
  }
}

class _InstalledIntegrationDetail extends StatelessWidget {
  const _InstalledIntegrationDetail({
    required this.server,
    required this.probe,
    required this.probing,
    required this.users,
  });

  final McpServerConfig server;
  final McpProbeResult? probe;
  final bool probing;
  final List<String> users;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tools = probe?.tools ?? const <String>[];
    return CatalogDetailGrid(
      entries: [
        (t.mcpTransportLabel, CatalogCodeBlock(server.toTransportLine())),
        (
          t.mcpStatusLabel,
          Text(
            probing ? t.mcpProbing : probe.toStatusDetail(t),
            style: const TextStyle(
              fontSize: 12,
            ).merge(probing ? CatalogMetaStyle.soft : probe.toMetaStyle()),
          ),
        ),
        if (tools.isNotEmpty) (t.mcpToolsLabel, CatalogChips(names: tools)),
        (
          t.mcpUsedByLabel,
          users.isEmpty
              ? CatalogDetailText(t.mcpUsers(0), soft: true)
              : CatalogChips(names: users),
        ),
        if (server.secretNames.isNotEmpty)
          (t.mcpCredentialsLabel, CatalogChips(names: server.secretNames)),
      ],
    );
  }
}

extension McpServerConfigPresentation on McpServerConfig {
  /// El destino corto de la línea de datos: el comando de un servidor local
  /// o el host de uno remoto.
  String toShortDetail() => switch (transport) {
    McpTransport.stdio => command,
    McpTransport.http || McpTransport.sse => switch (Uri.tryParse(url)?.host) {
      final String host when host.isNotEmpty => host,
      _ => url,
    },
  };

  /// «http · https://mcp.linear.app/mcp», «stdio · npx -y rea-mcp».
  String toTransportLine() => '${transport.alias} · $detail';
}

extension McpProbePresentation on McpProbeResult? {
  CatalogTone toTone() => switch (this) {
    null => .faint,
    McpProbeResult(ok: true) => .green,
    _ => .red,
  };

  TextStyle toMetaStyle() => switch (this) {
    null => CatalogMetaStyle.soft,
    McpProbeResult(ok: true) => CatalogMetaStyle.ok,
    _ => CatalogMetaStyle.error,
  };

  /// La línea corta: «respondió hace 2 min», «no responde: …», «sin probar».
  String toStatusLabel(AppLocalizations t) => switch (this) {
    null => t.mcpProbeNever,
    McpProbeResult(ok: true, :final at) => t.mcpProbeOk(at.toElapsed(t)),
    McpProbeResult(:final error) => t.mcpProbeFailed(error),
  };

  /// La del detalle: «responde · 62 tools · hace 2 min».
  String toStatusDetail(AppLocalizations t) => switch (this) {
    null => t.mcpProbeNever,
    McpProbeResult(ok: true, :final tools, :final at) => t.mcpProbeOkDetail(
      tools.length,
      at.toElapsed(t),
    ),
    McpProbeResult(:final error) => t.mcpProbeFailed(error),
  };
}
