import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_core/modules/boards/model/board.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/src/modules/boards/viewmodel/boards_viewmodel.dart';
import 'package:keel_ui/src/modules/machine/viewmodel/plan_accounts_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/ui/view/projects_sidebar.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_group_band.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_project_tabs.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/sidebar_layout_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

import '../support/offline_services.dart';

final _epoch = DateTime(2026, 8, 23);

String _project(String name) {
  final projects = ProjectsService.instance.notifier;
  projects.createProject(
    name: name,
    purpose: '',
    workingDirectory: '/tmp/keel-test-$name',
    profileIds: const [],
    workflowIds: const [],
    ruleNames: const [],
    knowledgeBaseNames: const [],
  );
  return projects.data.projects.firstWhere((entry) => entry.name == name).id;
}

/// A tab of the open project, by the word its label starts with: the rest of
/// the label is a count («Tableros 1») that each test checks on its own.
Finder _tab(String word) => find.descendant(
  of: find.byType(SidebarProjectTabs),
  matching: find.textContaining(RegExp('^$word ')),
);

void _board(String projectId, String name) {
  BoardsService.instance.notifier.upsert(
    Board(
      id: 'board-$name',
      projectId: projectId,
      name: name,
      createdAt: _epoch,
      updatedAt: _epoch,
    ),
  );
}

Future<void> _pumpSidebar(WidgetTester tester) {
  // The plan usage block at the foot of the sidebar.
  freezeAfterTest(() => PlanAccountsService.instance.notifier);
  return tester.pumpWidget(_app());
}

/// El sidebar suscripto de verdad al navegador, como en la app.
Widget _app() => MaterialApp(
  theme: buildAppTheme(),
  locale: const Locale('es'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Row(
      children: [
        ReactiveViewModelBuilder<WorkspaceViewModel, WorkspaceState>(
          viewmodel: WorkspaceService.instance.notifier,
          build: (workspace, navigator, keep) =>
              ReactiveViewModelBuilder<ProjectsViewModel, ProjectsState>(
                viewmodel: ProjectsService.instance.notifier,
                build: (state, viewmodel, keepProjects) => ProjectsSidebar(
                  state: state,
                  workspace: workspace,
                  onNewProject: () {},
                  onManageProjects: () {},
                  onManageAgents: () {},
                  onOpenMachine: () {},
                ),
              ),
        ),
      ],
    ),
  ),
);

void main() {
  setUpAll(LocalDatabase.markUnavailable);
  setUpAll(() => KeelStore.instance = const FlutterLocalDbStore());

  // La carga de disco se espera ANTES de sembrar. Con la base marcada como
  // no disponible devuelve vacío, pero devuelve tarde: sin esperarla, esa
  // respuesta pisa lo sembrado a mitad del test.
  // Se vacía borrando de verdad, no con `cleanState`: el `init` de estos
  // ViewModels no repone el estado inicial cuando ya cargó una vez, así que
  // lo del test anterior seguiría ahí.
  setUp(() async {
    await ProjectsService.instance.notifier.ready;
    await BoardsService.instance.notifier.ready;
    for (final board in [...BoardsService.instance.notifier.data.boards]) {
      BoardsService.instance.notifier.deleteBoard(board.id);
    }
    for (final project in [
      ...ProjectsService.instance.notifier.data.projects,
    ]) {
      ProjectsService.instance.notifier.deleteProject(project.id);
    }
    WorkspaceService.instance.notifier.cleanState();

    // La disposición del sidebar es persistente: sin vaciarla, los grupos
    // que arma un test aparecen en el siguiente.
    final layout = SidebarLayoutService.instance.notifier;
    await layout.ready;
    for (final kind in SidebarSectionKind.values) {
      final slots = layout.slotsFor(kind, const <String>[]);
      for (final slot in slots) {
        if (slot is SidebarGroupSlot) {
          await layout.ungroup(kind, slot.id, presentIds: const []);
        }
      }
    }
  });

  group('Estado, Tableros y Sesiones son las pestañas del proyecto', () {
    testWidgets('las tres, en ese orden', (tester) async {
      final projectId = _project('portal');
      WorkspaceService.instance.notifier.openProject(projectId);

      await _pumpSidebar(tester);
      await tester.pump();

      final labels = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(SidebarProjectTabs),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data!.split(' ').first)
          .toList();
      expect(labels, ['Estado', 'Tableros', 'Sesiones']);
    });

    testWidgets('sin tableros el menú no gasta cuatro líneas diciéndolo', (
      tester,
    ) async {
      final projectId = _project('portal');
      WorkspaceService.instance.notifier.openProject(projectId);

      await _pumpSidebar(tester);
      await tester.pump();

      expect(find.textContaining('Pedíselo a un agente'), findsNothing);
      expect(find.text('Tableros 0'), findsOneWidget);
    });

    testWidgets('los tableros se cuentan en la pestaña, no se listan', (
      tester,
    ) async {
      final projectId = _project('portal');
      WorkspaceService.instance.notifier.openNewSession(projectId);
      _board(projectId, 'Lanzar oferta');

      await _pumpSidebar(tester);
      await tester.pumpAndSettle();

      expect(find.text('Tableros 1'), findsOneWidget);
      expect(find.text('Lanzar oferta'), findsNothing);
      // Las sesiones sí: son la lista que cuelga del proyecto abierto.
      expect(find.text('Sesiones 1'), findsOneWidget);
      expect(find.text('Sesión nueva'), findsOneWidget);
    });

    testWidgets('y la cuenta es de cada proyecto, no de la barra entera', (
      tester,
    ) async {
      final portal = _project('portal');
      final tienda = _project('tienda');
      _board(portal, 'Lanzar oferta');
      _board(portal, 'Medir oferta');
      _board(tienda, 'Otro tablero');
      WorkspaceService.instance.notifier.openProject(portal);

      await _pumpSidebar(tester);
      await tester.pumpAndSettle();
      expect(find.text('Tableros 2'), findsOneWidget);

      WorkspaceService.instance.notifier.openProject(tienda);
      await tester.pumpAndSettle();

      expect(find.text('Tableros 1'), findsOneWidget);
      expect(find.text('Tableros 2'), findsNothing);
    });
  });

  group('navegar no choca entre secciones', () {
    testWidgets('una sesión, con un tablero abierto', (tester) async {
      final navigator = WorkspaceService.instance.notifier;
      final projectId = _project('portal');
      navigator.openNewSession(projectId);
      _board(projectId, 'Lanzar oferta');
      navigator.openBoard('board-Lanzar oferta');

      await _pumpSidebar(tester);
      await tester.pump();
      expect(navigator.data.lens, WorkspaceLens.board);

      // El bug del reporte: con el tablero adelante, tocar la sesión no
      // llevaba a ninguna parte.
      //
      // El pump largo no es adorno: la fila de una sesión escucha el doble
      // click para renombrar, así que el tap simple espera a que el doble se
      // rinda. Con un `pump()` pelado el gesto todavía no salió.
      await tester.tap(find.text('Sesión nueva'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(navigator.data.lens, WorkspaceLens.session);
    });

    testWidgets('la pestaña Tableros lleva a su pantalla', (tester) async {
      final navigator = WorkspaceService.instance.notifier;
      final projectId = _project('portal');
      navigator.openNewSession(projectId);

      await _pumpSidebar(tester);
      await tester.pump();

      await tester.tap(_tab('Tableros'));
      await tester.pump();
      expect(navigator.data.lens, WorkspaceLens.boards);
      expect(navigator.data.boardId, isNull);
    });

    testWidgets('y Estado también, desde un tablero', (tester) async {
      final navigator = WorkspaceService.instance.notifier;
      final projectId = _project('portal');
      _board(projectId, 'Lanzar oferta');
      navigator.openBoard('board-Lanzar oferta');

      await _pumpSidebar(tester);
      await tester.pump();

      await tester.tap(_tab('Estado'));
      await tester.pump();
      expect(navigator.data.lens, WorkspaceLens.projectState);
    });
  });

  group('el proyecto abierto se pliega', () {
    testWidgets('tocarlo de nuevo guarda sus pestañas y sus sesiones', (
      tester,
    ) async {
      final projectId = _project('portal');
      WorkspaceService.instance.notifier.openNewSession(projectId);

      await _pumpSidebar(tester);
      await tester.pumpAndSettle();
      expect(find.byType(SidebarProjectTabs), findsOneWidget);

      await tester.tap(find.text('portal'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('portal'), findsOneWidget);
      expect(find.byType(SidebarProjectTabs), findsNothing);
      expect(find.text('Sesión nueva'), findsNothing);
    });
  });

  group('acomodar la lista', () {
    /// Arrastra la fila de un proyecto sobre la de otro, apuntando al centro
    /// —que es el gesto de agrupar— y suelta.
    Future<void> arrastrarSobre(
      WidgetTester tester, {
      required String desde,
      required String hasta,
    }) async {
      final origen = tester.getCenter(find.text(desde));
      final destino = tester.getCenter(find.text(hasta));
      final gesto = await tester.startGesture(origen);
      // Un paso corto primero: el Draggable arranca recién cuando el puntero
      // se movió, y saltar directo al destino se pierde el arranque.
      await tester.pump(const Duration(milliseconds: 20));
      await gesto.moveTo(origen + const Offset(0, 6));
      await tester.pump();
      await gesto.moveTo(destino);
      await tester.pump();
      await gesto.up();
      await tester.pumpAndSettle();
      // El soltar cuenta como un click: sin esta pausa, el tap que hace el
      // test a continuación entra como doble click y abre el renombre en
      // vez de plegar.
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// La fila del grupo también renombra con doble click, así que un tap
    /// simple no cuenta hasta que vence el plazo del doble.
    Future<void> plegar(WidgetTester tester) async {
      await tester.tap(find.byType(SidebarGroupBand));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    testWidgets('arrastrar un proyecto sobre otro crea el grupo', (
      tester,
    ) async {
      _project('alfa');
      _project('beta');
      await _pumpSidebar(tester);
      await tester.pumpAndSettle();

      await arrastrarSobre(tester, desde: 'beta', hasta: 'alfa');

      expect(find.byType(SidebarGroupBand), findsOneWidget);
      final grupo = SidebarLayoutService.instance.notifier.groupOf(
        SidebarSectionKind.project,
        'alfa',
      );
      expect(grupo, isNull, reason: 'los grupos guardan ids, no nombres');
      expect(
        SidebarLayoutService.instance.notifier
            .slotsFor(SidebarSectionKind.project, [
              for (final p in ProjectsService.instance.notifier.data.projects)
                p.id,
            ])
            .whereType<SidebarGroupSlot>()
            .single
            .memberIds,
        hasLength(2),
      );
      // Los dos proyectos siguen visibles adentro del grupo.
      expect(find.text('alfa'), findsOneWidget);
      expect(find.text('beta'), findsOneWidget);
    });

    testWidgets('el galón del grupo lo pliega sin borrar nada', (tester) async {
      _project('alfa');
      _project('beta');
      await _pumpSidebar(tester);
      await tester.pumpAndSettle();
      await arrastrarSobre(tester, desde: 'beta', hasta: 'alfa');

      await plegar(tester);

      expect(find.text('alfa'), findsNothing);
      expect(find.byType(SidebarGroupBand), findsOneWidget);

      await plegar(tester);
      expect(find.text('alfa'), findsOneWidget);
    });

    testWidgets('plegado, el grupo marca que adentro está lo abierto', (
      tester,
    ) async {
      // Plegar es dejar de mirar el resto, no perder de vista dónde estás
      // parado. Cerrado no asoma ninguna fila, así que lo dice el
      // encabezado: sin esa marca no había forma de saber en qué grupo
      // buscar lo que tenés abierto.
      final alfa = _project('alfa');
      _project('beta');
      WorkspaceService.instance.notifier.openProject(alfa);
      await _pumpSidebar(tester);
      await tester.pumpAndSettle();
      await arrastrarSobre(tester, desde: 'beta', hasta: 'alfa');

      bool marcado() => tester
          .widget<SidebarGroupBand>(find.byType(SidebarGroupBand))
          .members
          .holdsSelection;
      expect(marcado(), isFalse, reason: 'abierto, lo dice la fila');

      await plegar(tester);

      expect(find.text('alfa'), findsNothing);
      expect(find.text('beta'), findsNothing);
      expect(marcado(), isTrue);

      WorkspaceService.instance.notifier.closeProject();
      await tester.pumpAndSettle();
      expect(marcado(), isFalse, reason: 'ya no hay nada abierto adentro');
    });

    testWidgets('el click derecho abre un menú y no borra el grupo', (
      tester,
    ) async {
      // Antes deshacía el grupo en el acto, sin preguntar y sin deshacer: la
      // fila desaparecía y los miembros quedaban sueltos.
      _project('alfa');
      _project('beta');
      await _pumpSidebar(tester);
      await tester.pumpAndSettle();
      await arrastrarSobre(tester, desde: 'beta', hasta: 'alfa');

      final centro = tester.getCenter(find.byType(SidebarGroupBand));
      final gesto = await tester.startGesture(
        centro,
        buttons: kSecondaryButton,
      );
      await gesto.up();
      await tester.pumpAndSettle();

      expect(find.textContaining('Quitar el grupo'), findsOneWidget);
      expect(find.text('Renombrar'), findsOneWidget);
      expect(find.byType(SidebarGroupBand), findsOneWidget);
    });

    testWidgets('el doble click renombra el grupo', (tester) async {
      _project('alfa');
      _project('beta');
      await _pumpSidebar(tester);
      await tester.pumpAndSettle();
      await arrastrarSobre(tester, desde: 'beta', hasta: 'alfa');

      await tester.tap(find.text('Grupo'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Grupo'), warnIfMissed: false);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Clientes');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Clientes'), findsOneWidget);
    });
  });
}
