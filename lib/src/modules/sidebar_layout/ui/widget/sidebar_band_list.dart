import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_drop_zone.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_group_band.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/sidebar_layout_viewmodel.dart';

/// La lista de proyectos con sus grupos: el encabezado de cada grupo, su
/// cuerpo con la guía lateral, «+ N más» y los proyectos sueltos.
///
/// El arrastre, el orden, el pliegue y el renombre son los mismos de
/// siempre —los de [SidebarLayoutViewModel]—; esta lista solo los dibuja con
/// la forma del mockup. Cada fila la dibuja quien llama.
///
/// [items] es el catálogo entero y [visibleIds] lo que deja la búsqueda: lo
/// que no se ve sigue contando al mover, o un arrastre con la búsqueda puesta
/// borraría de sus grupos a los proyectos que no coinciden.
class SidebarBandList<T> extends StatelessWidget {
  const SidebarBandList({
    super.key,
    required this.kind,
    required this.items,
    required this.idOf,
    required this.labelOf,
    required this.visibleIds,
    required this.rowBuilder,
    required this.belowBuilder,
    required this.runningSessions,
    required this.searching,
    this.selectedId,
  });

  final SidebarSectionKind kind;
  final List<T> items;
  final String Function(T item) idOf;

  /// El nombre que se ve pegado al cursor mientras se arrastra.
  final String Function(T item) labelOf;

  /// Los ids que se dibujan.
  final Set<String> visibleIds;

  final Widget Function(T item) rowBuilder;

  /// Lo que cuelga de un ítem y NO se arrastra con él: las pestañas y las
  /// sesiones del proyecto abierto.
  final Widget Function(T item) belowBuilder;

  /// Cuántas sesiones corren en cada ítem, por id; el que no figura no
  /// corre nada. El grupo suma las de los suyos.
  final Map<String, int> runningSessions;

  /// Con la búsqueda puesta se ven todos los que coinciden, también los de
  /// grupos plegados.
  final bool searching;

  /// Qué ítem está abierto ahora mismo, si es que alguno: un grupo plegado
  /// lo sigue mostrando para no perder de vista dónde estás.
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SidebarLayoutViewModel, SidebarLayoutState>(
      viewmodel: SidebarLayoutService.instance.notifier,
      build: (state, layout, keep) {
        final byId = {for (final item in items) idOf(item): item};
        final presentIds = byId.keys.toList();
        final slots = layout.visibleSlotsFor(kind, presentIds, visibleIds);
        return Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            ...slots.map(
              (slot) => switch (slot) {
                SidebarItemSlot(:final itemId) => _BandItem<T>(
                  list: this,
                  item: byId[itemId],
                  presentIds: presentIds,
                ),
                SidebarGroupSlot() => _Band<T>(
                  list: this,
                  group: slot,
                  byId: byId,
                  presentIds: presentIds,
                ),
              },
            ),
          ],
        );
      },
    );
  }
}

/// Un grupo: su encabezado (que también se arrastra y recibe) y su cuerpo.
class _Band<T> extends StatelessWidget {
  const _Band({
    required this.list,
    required this.group,
    required this.byId,
    required this.presentIds,
  });

  final SidebarBandList<T> list;
  final SidebarGroupSlot group;
  final Map<String, T> byId;
  final List<String> presentIds;

  @override
  Widget build(BuildContext context) {
    final layout = SidebarLayoutService.instance.notifier;
    final kind = list.kind;
    final members = layout.bandMembers(
      group,
      visibleIds: list.visibleIds,
      selectedId: list.selectedId,
      runningSessions: list.runningSessions,
      searching: list.searching,
    );
    if (!members.isVisible) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SidebarDropZone(
          id: group.id,
          kind: kind,
          label: group.name,
          onDropped: (draggedId, spot) => layout.drop(
            kind,
            draggedId: draggedId,
            targetId: group.id,
            spot: spot,
            presentIds: presentIds,
          ),
          child: SidebarGroupBand(
            group: group,
            renameNow: layout.consumeJustCreated(group.id),
            members: members,
            onToggle: () =>
                layout.toggleGroup(kind, group.id, presentIds: presentIds),
            onRename: (name) => layout.renameGroup(
              kind,
              group.id,
              name,
              presentIds: presentIds,
            ),
            onRemove: () =>
                layout.ungroup(kind, group.id, presentIds: presentIds),
          ),
        ),
        if (members.hasBody)
          SidebarGroupGuide(
            color: memberColorFor(members.paletteIndex),
            children: [
              if (members.showsEmptyHint) const SidebarGroupBandEmpty(),
              ...members.shown.map(
                (id) => _BandItem<T>(
                  list: list,
                  item: byId[id],
                  presentIds: presentIds,
                ),
              ),
              if (members.hasHidden)
                SidebarGroupMore(
                  hidden: members.hidden,
                  onTap: () => layout.showWholeBand(group.id),
                ),
            ],
          ),
      ],
    );
  }
}

/// Un ítem: su fila, que se arrastra y recibe, y lo que cuelga de ella.
class _BandItem<T> extends StatelessWidget {
  const _BandItem({
    required this.list,
    required this.item,
    required this.presentIds,
  });

  final SidebarBandList<T> list;

  /// Null cuando lo guardado apunta a algo que ya no existe.
  final T? item;
  final List<String> presentIds;

  @override
  Widget build(BuildContext context) {
    final current = item;
    if (current == null) return const SizedBox.shrink();
    final id = list.idOf(current);
    final layout = SidebarLayoutService.instance.notifier;
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SidebarDropZone(
          id: id,
          kind: list.kind,
          label: list.labelOf(current),
          onDropped: (draggedId, spot) => layout.drop(
            list.kind,
            draggedId: draggedId,
            targetId: id,
            spot: spot,
            presentIds: presentIds,
          ),
          child: list.rowBuilder(current),
        ),
        list.belowBuilder(current),
      ],
    );
  }
}
