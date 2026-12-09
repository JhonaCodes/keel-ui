import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_drop_zone.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_group_row.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/sidebar_layout_viewmodel.dart';

/// Una de las listas acomodables del sidebar, con sus grupos:
/// requerimientos y agentes sueltos. Los proyectos usan `SidebarBandList`,
/// que tiene la forma del mockup pero la misma mecánica.
///
/// Existe para que las secciones se acomoden EXACTAMENTE igual. Cada sección sigue dibujando su propia fila —un
/// proyecto no se ve como un agente— pero el arrastre, los grupos, el
/// pliegue y el orden son de acá, una sola vez.
class SidebarSectionList<T> extends StatelessWidget {
  const SidebarSectionList({
    super.key,
    required this.kind,
    required this.items,
    required this.idOf,
    required this.labelOf,
    required this.rowBuilder,
    this.selectedId,
    this.runningIds = const {},
  });

  final SidebarSectionKind kind;
  final List<T> items;
  final String Function(T item) idOf;

  /// El nombre que se ve pegado al cursor mientras se arrastra.
  final String Function(T item) labelOf;

  final Widget Function(T item) rowBuilder;

  /// Qué ítem está abierto ahora mismo, si es que alguno.
  ///
  /// La lista lo necesita para no esconderlo: un grupo plegado dejaba de
  /// construir a sus miembros y lo abierto desaparecía de la barra sin dejar
  /// rastro, así que no había forma de saber en qué grupo estabas parado.
  final String? selectedId;

  /// Los ítems que están trabajando ahora. El encabezado de un grupo suma
  /// los suyos: plegado, es lo único que queda para decirlo.
  final Set<String> runningIds;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SidebarLayoutViewModel, SidebarLayoutState>(
      viewmodel: SidebarLayoutService.instance.notifier,
      build: (state, layout, keep) {
        final byId = {for (final item in items) idOf(item): item};
        final presentIds = byId.keys.toList();
        return Column(
          mainAxisSize: .min,
          children: [
            ...layout
                .slotsFor(kind, presentIds)
                .map(
                  (slot) => switch (slot) {
                    SidebarItemSlot(:final itemId) => _SectionItem<T>(
                      list: this,
                      item: byId[itemId],
                      presentIds: presentIds,
                      indented: false,
                    ),
                    SidebarGroupSlot() => _SectionGroup<T>(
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

/// Un grupo de la sección: su fila y, abierto, sus miembros.
class _SectionGroup<T> extends StatelessWidget {
  const _SectionGroup({
    required this.list,
    required this.group,
    required this.byId,
    required this.presentIds,
  });

  final SidebarSectionList<T> list;
  final SidebarGroupSlot group;
  final Map<String, T> byId;
  final List<String> presentIds;

  @override
  Widget build(BuildContext context) {
    final layout = SidebarLayoutService.instance.notifier;
    final kind = list.kind;
    return Column(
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
          child: SidebarGroupRow(
            group: group,
            onToggle: () =>
                layout.toggleGroup(kind, group.id, presentIds: presentIds),
            onRename: (name) => layout.renameGroup(
              kind,
              group.id,
              name,
              presentIds: presentIds,
            ),
            onUngroup: () =>
                layout.ungroup(kind, group.id, presentIds: presentIds),
            containsSelection: layout.groupContains(group, list.selectedId),
            runningCount: layout.runningInGroup(group, list.runningIds),
          ),
        ),
        // Plegado, se sigue mostrando lo que está abierto —y solo eso—, como
        // hace Slack: plegar es dejar de mirar el resto, no perder de vista
        // dónde estás.
        ...layout
            .groupMembersShown(group, selectedId: list.selectedId)
            .map(
              (memberId) => _SectionItem<T>(
                list: list,
                item: byId[memberId],
                presentIds: presentIds,
                indented: true,
              ),
            ),
      ],
    );
  }
}

/// Un ítem de la sección, que se arrastra y recibe.
class _SectionItem<T> extends StatelessWidget {
  const _SectionItem({
    required this.list,
    required this.item,
    required this.presentIds,
    required this.indented,
  });

  final SidebarSectionList<T> list;

  /// Null cuando lo guardado apunta a algo que ya no existe.
  final T? item;
  final List<String> presentIds;
  final bool indented;

  @override
  Widget build(BuildContext context) {
    final current = item;
    if (current == null) return const SizedBox.shrink();
    final id = list.idOf(current);
    final layout = SidebarLayoutService.instance.notifier;
    return SidebarDropZone(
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
      child: Padding(
        padding: EdgeInsets.only(left: indented ? 12 : 0),
        child: list.rowBuilder(current),
      ),
    );
  }
}

/// El encabezado de una sección, que además saca cosas de un grupo.
///
/// Soltar acá arriba es la forma de deshacer una agrupación sin tener que
/// apuntarle a un hueco entre dos filas: el destino más grande y más obvio
/// de la sección es su propio título.
class SidebarSectionDropHead extends StatelessWidget {
  const SidebarSectionDropHead({
    super.key,
    required this.kind,
    required this.presentIds,
    required this.child,
  });

  final SidebarSectionKind kind;
  final List<String> presentIds;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DragTarget<SidebarDragData>(
      onWillAcceptWithDetails: (details) => details.data.kind == kind,
      onAcceptWithDetails: (details) {
        SidebarLayoutService.instance.notifier.moveToRoot(
          kind,
          details.data.id,
          presentIds: presentIds,
        );
      },
      builder: (context, candidate, rejected) => DecoratedBox(
        decoration: BoxDecoration(
          color: candidate.isEmpty
              ? null
              : scheme.primary.withValues(alpha: 0.12),
        ),
        child: child,
      ),
    );
  }
}
