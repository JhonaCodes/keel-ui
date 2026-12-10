import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/integrations/mcp_catalog/mcp_catalog.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_probe_result.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_server_config.dart';
import 'package:keel_core/modules/mcp_servers/service/mcp_servers_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

/// Thin mirror over [McpServersStore] (keel_core): the real registration,
/// validation and probing logic lives there so keel-server can
/// run it without Flutter.
class McpServersViewModel extends StoreMirrorViewModel<McpServersState> {
  McpServersViewModel() : super(McpServersStore.instance);

  Future<void> get ready => McpServersStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'mcp_servers';
  static const filterInstalled = 'installed';
  static const filterAvailable = 'available';
  static const filterFailing = 'failing';

  /// Las instaladas que deja ver la búsqueda y el filtro de la lista.
  List<McpServerConfig> get visibleServers {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final server in data.servers)
        if (view.accepts(_serverSearchText(server), tags: _serverTags(server)))
          server,
    ];
  }

  /// Las fichas del catálogo todavía sin instalar que deja ver la búsqueda y
  /// el filtro, agrupadas por categoría (sin las categorías que quedan
  /// vacías).
  Map<McpCatalogCategory, List<McpCatalogEntry>> get visibleCatalog {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return {
      for (final group in _available.entries)
        if (group.value.where(
              (entry) => view.accepts(
                _entrySearchText(entry),
                tags: const {filterAvailable},
              ),
            )
            case final entries when entries.isNotEmpty)
          group.key: entries.toList(),
    };
  }

  /// Cuántas se ven ahora: instaladas más fichas disponibles.
  int get visibleCount =>
      visibleServers.length +
      visibleCatalog.values.fold(0, (total, entries) => total + entries.length);

  /// Instaladas más fichas disponibles, sin filtro.
  int get totalCount =>
      data.servers.length +
      _available.values.fold(0, (total, entries) => total + entries.length);

  /// Si va el aviso de «todavía ninguna»: no hay nada instalado y la vista
  /// es la que mostraría las instaladas, sin búsqueda.
  bool get showsNothingInstalled {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return data.servers.isEmpty &&
        view.query.trim().isEmpty &&
        (view.filter == CatalogListView.all || view.filter == filterInstalled);
  }

  McpProbeResult? probeOf(McpServerConfig server) => data.probes[server.id];

  bool isProbing(McpServerConfig server) => data.probing.contains(server.id);

  /// Respondió mal la última vez que se probó. Sin probar no es fallar.
  bool isFailing(McpServerConfig server) => switch (probeOf(server)) {
    McpProbeResult(ok: false) => true,
    _ => false,
  };

  bool isLocked(McpServerConfig server) => CatalogLocksService.instance.notifier
      .isLocked(CatalogLockKind.mcpServer, server.name);

  /// Los agentes que la tienen asignada, por nombre. Una integración que no
  /// usa nadie no le llega a ningún turno.
  List<String> usersOf(McpServerConfig server) => [
    for (final profile in AgentProfilesService.instance.notifier.data.profiles)
      if (profile.mcpServers.contains(server.name)) profile.name,
  ];

  /// Las fichas del catálogo que todavía no se instalaron.
  Map<McpCatalogCategory, List<McpCatalogEntry>> get _available =>
      mcpCatalogByCategory(
        excludingIds: {
          for (final server in data.servers)
            if (server.catalogId.isNotEmpty) server.catalogId,
        },
      );

  Set<String> _serverTags(McpServerConfig server) => {
    filterInstalled,
    if (isFailing(server)) filterFailing,
  };

  String _serverSearchText(McpServerConfig server) => [
    server.name,
    server.detail,
    mcpCatalogEntryFor(server.catalogId)?.tagline ?? '',
    ...usersOf(server),
  ].join(' ');

  String _entrySearchText(McpCatalogEntry entry) =>
      [entry.name, entry.serverName, entry.tagline].join(' ');

  String? installFromCatalog(McpCatalogEntry entry) =>
      McpServersStore.instance.installFromCatalog(entry);

  Future<void> probeServer(String id) =>
      McpServersStore.instance.probeServer(id);

  List<McpServerConfig> serversByNames(List<String> names) =>
      McpServersStore.instance.serversByNames(names);

  McpServerConfig? serverNamed(String name) =>
      McpServersStore.instance.serverNamed(name);

  String? createServer({
    required String name,
    required McpTransport transport,
    required String command,
    required List<String> args,
    required Map<String, String> env,
    required Map<String, String> secretEnv,
    required String url,
    required Map<String, String> headers,
    String catalogId = '',
  }) => McpServersStore.instance.createServer(
    name: name,
    transport: transport,
    command: command,
    args: args,
    env: env,
    secretEnv: secretEnv,
    url: url,
    headers: headers,
    catalogId: catalogId,
  );

  String? updateServer(
    String id, {
    required String name,
    required McpTransport transport,
    required String command,
    required List<String> args,
    required Map<String, String> env,
    required Map<String, String> secretEnv,
    required String url,
    required Map<String, String> headers,
    String? catalogId,
  }) => McpServersStore.instance.updateServer(
    id,
    name: name,
    transport: transport,
    command: command,
    args: args,
    env: env,
    secretEnv: secretEnv,
    url: url,
    headers: headers,
    catalogId: catalogId,
  );

  void deleteServer(String id) => McpServersStore.instance.deleteServer(id);
}

mixin McpServersService {
  static final ReactiveNotifier<McpServersViewModel> instance =
      ReactiveNotifier<McpServersViewModel>(() => McpServersViewModel());
}
