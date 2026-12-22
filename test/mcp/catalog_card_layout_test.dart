import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/mcp_catalog/mcp_catalog.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_probe_result.dart';
import 'package:keel_core/modules/mcp_servers/model/mcp_server_config.dart';
import 'package:keel_core/modules/mcp_servers/service/mcp_servers_store.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/widget/catalog_entry_card.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/widget/installed_integration_card.dart';

/// The widths the integrations panel can take: it opens at 1000, but
/// `showFormPanel` caps it to `window - 120` when the window is smaller.
const _panelWidths = [1000.0, 780.0, 620.0];

/// The narrowest one: the worst case for a row that keeps its actions inline.
const _narrowest = 620.0;

/// [card] inside the same scrolling list the screen puts it in.
Future<void> _pumpInPanel(
  WidgetTester tester,
  Widget card, {
  double width = _narrowest,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      // The widgets under test read AppLocalizations; without the
      // delegates `AppLocalizations.of` returns null and build throws.
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(),
      home: Scaffold(body: CatalogListBody(children: [card])),
    ),
  );
}

void main() {
  setUpAll(LocalDatabase.markUnavailable);
  setUpAll(() => KeelStore.instance = const FlutterLocalDbStore());

  // Which row is open lives in a singleton: without resetting it, a row
  // opened by one test starts open in the next one. Not `cleanState`: this
  // ViewModel's `init` does not put the initial state back.
  setUp(
    () => CatalogListService.instance.notifier.updateState(
      const CatalogListsState(),
    ),
  );

  group('las tarjetas del catálogo entran en el panel', () {
    for (final entry in kMcpCatalog) {
      testWidgets('${entry.id} no desborda, ni cerrada ni abierta', (
        tester,
      ) async {
        await _pumpInPanel(tester, CatalogEntryCard(entry: entry));

        expect(tester.takeException(), isNull);
        expect(find.text(entry.name), findsOneWidget);

        await tester.tap(find.text(entry.name));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(CatalogDetailGrid), findsOneWidget);
      });
    }

    testWidgets('tampoco con un nombre y un tagline mucho más largos', (
      tester,
    ) async {
      const largo = McpCatalogEntry(
        id: 'largo',
        name:
            'Un servicio con un nombre deliberadamente largo, más largo que '
            'cualquiera del catálogo, para que no entre en la fila',
        tagline:
            'Una descripción deliberadamente larga que no entra en dos '
            'líneas ni en tres, para ver qué hace la tarjeta cuando el '
            'texto se le va de las manos.',
        category: McpCatalogCategory.trabajo,
        auth: McpCatalogAuth.oauth,
        transport: McpTransport.stdio,
        serverName: 'largo',
        command: 'npx',
        args: ['-y', '@un/paquete-con-un-nombre-interminable@latest'],
        docsUrl: 'https://ejemplo',
        glyph: 'LA',
        colorIndex: 0,
      );

      await _pumpInPanel(tester, const CatalogEntryCard(entry: largo));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(largo.name));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CatalogDetailGrid), findsOneWidget);
    });
  });

  group('la tarjeta de una instalada aguanta el panel angosto', () {
    final server = McpServerConfig(
      id: 'x',
      name: 'atlassian-search-con-nombre-largo',
      transport: McpTransport.stdio,
      command: 'uvx',
      args: const ['mcp-atlassian', '--transport', 'stdio'],
      createdAt: DateTime(2026),
      catalogId: 'atlassian',
    );

    // The card reads its probe from the store, so the 98 tools have to be
    // seeded there; the disk load is awaited first or it would overwrite them.
    setUp(() async {
      await McpServersStore.instance.ready;
      McpServersStore.instance.updateState(
        McpServersState(
          servers: [server],
          probes: {
            server.id: McpProbeResult(
              ok: true,
              at: DateTime.now(),
              serverName: 'mcp-atlassian',
              tools: List.generate(98, (i) => 'tool_$i'),
            ),
          },
        ),
      );
    });
    tearDown(
      () => McpServersStore.instance.updateState(const McpServersState()),
    );

    for (final width in _panelWidths) {
      testWidgets('a $width de ancho, cerrada y abierta', (tester) async {
        await _pumpInPanel(
          tester,
          InstalledIntegrationCard(server: server),
          width: width,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(server.name));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // The probe reached the card: its tools are on screen.
        expect(find.text('tool_0'), findsOneWidget);
      });
    }
  });
}
