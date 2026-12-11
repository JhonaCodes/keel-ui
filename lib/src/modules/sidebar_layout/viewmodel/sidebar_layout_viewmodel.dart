import 'dart:async';

import 'package:logger_rs/logger_rs.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_band_members.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/repository/sidebar_layout_repository.dart';
import 'package:keel_core/shared/shared.dart';

/// Dónde se soltó algo sobre una fila.
///
/// Un solo gesto —arrastrar— tiene que poder hacer dos cosas distintas, y la
/// zona de la fila es lo que las separa sin ambigüedad: por los bordes se
/// ordena, por el medio se agrupa. Es lo mismo que hace cualquier gestor de
/// archivos, y por eso no hay que explicarlo.
enum SidebarDropSpot { before, after, into }

/// El nombre con el que nace un grupo. Se renombra con doble click, igual
/// que un proyecto o una sesión.
const kDefaultSidebarGroupName = 'Grupo';

/// El nombre con el que nace una banda de proyectos creada con el botón.
const kDefaultProjectBandName = 'Nuevo grupo';

class SidebarLayoutViewModel extends ViewModel<SidebarLayoutState> {
  SidebarLayoutViewModel() : super(const SidebarLayoutState());

  final _repository = SidebarLayoutRepository();

  /// En Proyectos los grupos son BANDAS: etiquetas que el usuario crea a
  /// propósito (trabajo, personal…), así que viven aunque queden vacías o
  /// con un solo proyecto. En las otras secciones un grupo sigue naciendo de
  /// juntar dos cosas y se deshace solo cuando ya no agrupa nada.
  static bool keepsGroups(SidebarSectionKind kind) =>
      kind == SidebarSectionKind.project;

  /// La banda recién creada, para que su fila entre directo a renombrarse.
  /// No es estado: se consume una vez y no se dibuja.
  String? _justCreatedGroupId;

  /// True una sola vez, para la banda que se acaba de crear.
  bool consumeJustCreated(String groupId) {
    if (_justCreatedGroupId != groupId) return false;
    _justCreatedGroupId = null;
    return true;
  }

  Future<void>? _ready;
  Future<void> get ready => _ready ??= _load();

  @override
  void init() {
    if (_ready == null) updateSilently(const SidebarLayoutState());
    unawaited(ready);
  }

  Future<void> _load() async {
    try {
      final layouts = await _repository.load();
      final open = await _repository.loadOpenSections();
      updateState(
        data.copyWith(
          layouts: {for (final layout in layouts) layout.kind: layout},
          openSections: open,
        ),
      );
    } catch (error) {
      Log.e('No pude leer cómo estaba acomodado el sidebar', error: error);
    }
  }

  /// Lo que hay que dibujar en [kind], en orden.
  ///
  /// [presentIds] es el catálogo — la verdad. Lo guardado es una pista: lo
  /// que existe y no figura aparece igual, al final; lo que figura y ya no
  /// existe se descarta. Esta función NO escribe: reconciliar mientras se
  /// dibuja tiene que ser barato y no puede disparar un guardado por frame.
  List<SidebarSlot> slotsFor(
    SidebarSectionKind kind,
    Iterable<String> presentIds,
  ) {
    final present = presentIds.toList();
    final remaining = present.toSet();
    final slots = <SidebarSlot>[];

    for (final slot in data.layoutOf(kind).slots) {
      switch (slot) {
        case SidebarItemSlot(:final itemId):
          if (remaining.remove(itemId)) slots.add(slot);
        case SidebarGroupSlot(:final memberIds):
          final members = [
            for (final id in memberIds)
              if (remaining.remove(id)) id,
          ];
          // Un grupo que se quedó sin nada que mostrar no se dibuja —salvo
          // una banda, que es una etiqueta—. No se borra acá —esto no
          // escribe—: lo limpia la próxima operación.
          if (members.isNotEmpty || keepsGroups(kind)) {
            slots.add(slot.copyWith(memberIds: members));
          }
      }
    }

    // Lo nuevo va al final y en el orden del catálogo, que es el único que
    // esta capa conoce.
    for (final id in present) {
      if (remaining.contains(id)) slots.add(SidebarItemSlot(id));
    }
    return slots;
  }

  /// El grupo al que pertenece [itemId], si pertenece a alguno.
  SidebarGroupSlot? groupOf(SidebarSectionKind kind, String itemId) {
    for (final slot in data.layoutOf(kind).slots) {
      if (slot is SidebarGroupSlot && slot.memberIds.contains(itemId)) {
        return slot;
      }
    }
    return null;
  }

  /// Suelta [draggedId] sobre [targetId].
  ///
  /// [draggedId] y [targetId] pueden ser un ítem o un grupo — el sidebar deja
  /// mover las dos cosas. Soltar algo sobre sí mismo, o un grupo dentro de
  /// otro, no hace nada: son las dos formas de pedir lo imposible.
  Future<void> drop(
    SidebarSectionKind kind, {
    required String draggedId,
    required String targetId,
    required SidebarDropSpot spot,
    required Iterable<String> presentIds,
  }) async {
    if (draggedId == targetId) return;
    final slots = [...slotsFor(kind, presentIds)];
    final dragged = _takeOut(slots, draggedId, keepGroups: keepsGroups(kind));
    if (dragged == null) return;

    if (spot == SidebarDropSpot.into) {
      // Un grupo no entra en ningún lado: se ordena, no se anida.
      if (dragged is! SidebarItemSlot) {
        _insertRelative(slots, dragged, targetId, SidebarDropSpot.after);
      } else {
        _insertInto(slots, dragged.itemId, targetId);
      }
    } else {
      _insertRelative(slots, dragged, targetId, spot);
    }

    await _store(kind, slots);
  }

  /// Saca [itemId] de su grupo y lo deja suelto al final de la sección. Es lo
  /// que pasa al soltarlo sobre el encabezado.
  Future<void> moveToRoot(
    SidebarSectionKind kind,
    String itemId, {
    required Iterable<String> presentIds,
  }) async {
    if (groupOf(kind, itemId) == null) return;
    final slots = [...slotsFor(kind, presentIds)];
    final taken = _takeOut(slots, itemId, keepGroups: keepsGroups(kind));
    if (taken == null) return;
    slots.add(taken);
    await _store(kind, slots);
  }

  /// Crea una banda vacía al final de [kind], o con [itemId] adentro, y la
  /// deja lista para renombrarse. Devuelve su id.
  Future<String> createGroup(
    SidebarSectionKind kind, {
    required Iterable<String> presentIds,
    String? itemId,
  }) async {
    final slots = [...slotsFor(kind, presentIds)];
    if (itemId != null) {
      _takeOut(slots, itemId, keepGroups: keepsGroups(kind));
    }
    final group = SidebarGroupSlot(
      id: generateUuidV4(),
      name: kDefaultProjectBandName,
      memberIds: [?itemId],
    );
    slots.add(group);
    _justCreatedGroupId = group.id;
    await _store(kind, slots);
    return group.id;
  }

  /// Mete [itemIds] en la banda que se llama [name], y si no hay ninguna la
  /// crea con ese nombre. Guarda una sola vez.
  ///
  /// A diferencia de [createGroup], la fila no queda lista para renombrarse:
  /// el nombre ya viene dado. Devuelve el error en castellano, o null.
  Future<String?> fillNamedGroup(
    SidebarSectionKind kind, {
    required String name,
    required Iterable<String> itemIds,
    required Iterable<String> presentIds,
  }) async {
    final invalid = validateGroupName(name);
    if (invalid != null) return invalid;
    final clean = name.trim();
    final slots = [...slotsFor(kind, presentIds)];
    final named = [
      for (final slot in slots)
        if (slot is SidebarGroupSlot && slot.name == clean) slot,
    ];
    if (named.length > 1) {
      return 'Hay ${named.length} grupos llamados «$clean»: renombrá uno '
          'antes de meter proyectos por nombre.';
    }
    final group =
        named.firstOrNull ??
        SidebarGroupSlot(
          id: generateUuidV4(),
          name: clean,
          memberIds: const [],
        );
    if (named.isEmpty) slots.add(group);
    for (final id in itemIds.toSet()) {
      if (group.memberIds.contains(id)) continue;
      _takeOut(slots, id, keepGroups: keepsGroups(kind));
      _insertInto(slots, id, group.id);
    }
    await _store(kind, slots);
    return null;
  }

  /// Mueve [itemId] al final de la banda [groupId].
  Future<void> moveToGroup(
    SidebarSectionKind kind,
    String itemId,
    String groupId, {
    required Iterable<String> presentIds,
  }) async {
    if (groupOf(kind, itemId)?.id == groupId) return;
    final slots = [...slotsFor(kind, presentIds)];
    final taken = _takeOut(slots, itemId, keepGroups: keepsGroups(kind));
    if (taken == null) return;
    _insertInto(slots, itemId, groupId);
    await _store(kind, slots);
  }

  /// Las bandas de [kind], para el menú «Mover a…».
  List<SidebarGroupSlot> groupsOf(SidebarSectionKind kind) => [
    for (final slot in data.layoutOf(kind).slots)
      if (slot is SidebarGroupSlot) slot,
  ];

  /// Deshace el grupo: sus miembros quedan sueltos, en el mismo lugar y en el
  /// mismo orden en que estaban adentro.
  Future<void> ungroup(
    SidebarSectionKind kind,
    String groupId, {
    required Iterable<String> presentIds,
  }) async {
    final slots = [...slotsFor(kind, presentIds)];
    final index = slots.indexWhere(
      (slot) => slot is SidebarGroupSlot && slot.id == groupId,
    );
    if (index < 0) return;
    final group = slots.removeAt(index) as SidebarGroupSlot;
    slots.insertAll(index, [
      for (final id in group.memberIds) SidebarItemSlot(id),
    ]);
    await _store(kind, slots);
  }

  /// Lo que hace inválido el nombre de un grupo, o null. Lo comparten el
  /// renombrado de la barra y las tools de Keel AI: un nombre que una acepta
  /// y la otra no sería un grupo que no se puede volver a renombrar.
  static String? validateGroupName(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'El grupo necesita un nombre.';
    if (clean.length > 24) return 'Máximo 24 caracteres.';
    return null;
  }

  /// Devuelve el error en castellano, o null. Misma convención que el resto
  /// de los CRUD de la app, así se enchufa directo en [InlineRenameField].
  String? renameGroup(
    SidebarSectionKind kind,
    String groupId,
    String name, {
    required Iterable<String> presentIds,
  }) {
    final invalid = validateGroupName(name);
    if (invalid != null) return invalid;
    final clean = name.trim();

    final slots = [
      for (final slot in slotsFor(kind, presentIds))
        if (slot is SidebarGroupSlot && slot.id == groupId)
          slot.copyWith(name: clean)
        else
          slot,
    ];
    unawaited(_store(kind, slots));
    return null;
  }

  Future<void> toggleGroup(
    SidebarSectionKind kind,
    String groupId, {
    required Iterable<String> presentIds,
  }) async {
    final slots = [
      for (final slot in slotsFor(kind, presentIds))
        if (slot is SidebarGroupSlot && slot.id == groupId)
          slot.copyWith(collapsed: !slot.collapsed)
        else
          slot,
    ];
    await _store(kind, slots);
  }

  // ── mecánica ────────────────────────────────────────────────────────

  /// Saca [id] de donde esté —raíz o adentro de un grupo— y lo devuelve.
  ///
  /// Un grupo que queda con menos de dos miembros desaparece acá mismo, y el
  /// que sobra vuelve a la raíz EN EL LUGAR del grupo. Un grupo nace de
  /// juntar dos cosas; con una sola adentro ya no agrupa nada, y quedaría
  /// como el resto de una mudanza en vez de como una decisión.
  ///
  /// Con [keepGroups] —las bandas— el grupo se queda aunque quede vacío.
  static SidebarSlot? _takeOut(
    List<SidebarSlot> slots,
    String id, {
    bool keepGroups = false,
  }) {
    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      if (slot is SidebarItemSlot && slot.itemId == id) {
        return slots.removeAt(i);
      }
      if (slot is SidebarGroupSlot) {
        if (slot.id == id) return slots.removeAt(i);
        if (slot.memberIds.contains(id)) {
          final members = [
            for (final member in slot.memberIds)
              if (member != id) member,
          ];
          if (keepGroups) {
            slots[i] = slot.copyWith(memberIds: members);
          } else if (members.isEmpty) {
            slots.removeAt(i);
          } else if (members.length == 1) {
            slots[i] = SidebarItemSlot(members.single);
          } else {
            slots[i] = slot.copyWith(memberIds: members);
          }
          return SidebarItemSlot(id);
        }
      }
    }
    return null;
  }

  /// Mete [itemId] adentro de [targetId]: si el destino es un grupo, al final
  /// de sus miembros; si es un ítem suelto, nace un grupo con los dos.
  static void _insertInto(
    List<SidebarSlot> slots,
    String itemId,
    String targetId,
  ) {
    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      if (slot is SidebarGroupSlot && slot.id == targetId) {
        slots[i] = slot.copyWith(memberIds: [...slot.memberIds, itemId]);
        return;
      }
      if (slot is SidebarItemSlot && slot.itemId == targetId) {
        slots[i] = SidebarGroupSlot(
          id: generateUuidV4(),
          name: kDefaultSidebarGroupName,
          memberIds: [targetId, itemId],
        );
        return;
      }
      // Soltar sobre un miembro de un grupo es soltar sobre el grupo: lo que
      // el usuario ve es que apuntó adentro.
      if (slot is SidebarGroupSlot && slot.memberIds.contains(targetId)) {
        final members = [...slot.memberIds];
        members.insert(members.indexOf(targetId) + 1, itemId);
        slots[i] = slot.copyWith(memberIds: members);
        return;
      }
    }
    slots.add(SidebarItemSlot(itemId));
  }

  static void _insertRelative(
    List<SidebarSlot> slots,
    SidebarSlot dragged,
    String targetId,
    SidebarDropSpot spot,
  ) {
    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      final isTarget =
          (slot is SidebarItemSlot && slot.itemId == targetId) ||
          (slot is SidebarGroupSlot && slot.id == targetId);
      if (isTarget) {
        slots.insert(spot == SidebarDropSpot.before ? i : i + 1, dragged);
        return;
      }
      // Ordenar contra un miembro de un grupo ordena ADENTRO del grupo, que
      // es lo que se está viendo.
      if (slot is SidebarGroupSlot &&
          slot.memberIds.contains(targetId) &&
          dragged is SidebarItemSlot) {
        final members = [...slot.memberIds];
        final at = members.indexOf(targetId);
        members.insert(
          spot == SidebarDropSpot.before ? at : at + 1,
          dragged.itemId,
        );
        slots[i] = slot.copyWith(memberIds: members);
        return;
      }
    }
    slots.add(dragged);
  }

  /// Cuántos proyectos muestra un grupo abierto antes de «+ N más».
  static const bandPreviewSize = 4;

  /// La clave de «En curso» plegada. Se guarda la PLEGADA porque el default
  /// es verla: es el atajo a lo que está trabajando.
  static const _runningNowFoldedKey = 'running-now:folded';

  /// La clave de un grupo desplegado entero, más allá de su vista previa.
  static String _bandAllKey(String groupId) => 'band-all:$groupId';

  bool get isRunningNowFolded => isSectionOpen(_runningNowFoldedKey);

  Future<void> toggleRunningNow() => toggleSection(_runningNowFoldedKey);

  /// Muestra todos los proyectos del grupo, no solo su vista previa.
  Future<void> showWholeBand(String groupId) async {
    if (isSectionOpen(_bandAllKey(groupId))) return;
    await toggleSection(_bandAllKey(groupId));
  }

  /// Un grupo de proyectos ya resuelto para dibujarse.
  ///
  /// - Buscando, todos los que coinciden, y si no coincide ninguno el grupo
  ///   no se dibuja: esconder un resultado detrás de «+ N más» sería buscar
  ///   dos veces.
  /// - Plegado, solo el abierto, como hace Slack: plegar es dejar de mirar el
  ///   resto, no perder de vista dónde estás.
  /// - Abierto, los primeros [bandPreviewSize] más el abierto y los que
  ///   corren aunque queden más abajo; el resto va a «+ N más».
  SidebarBandMembers bandMembers(
    SidebarGroupSlot slot, {
    required Set<String> visibleIds,
    required String? selectedId,
    required Map<String, int> runningSessions,
    required bool searching,
  }) {
    final members = slot.memberIds.where(visibleIds.contains).toList();
    final base = SidebarBandMembers(
      showsEmptyHint: !searching && !slot.collapsed && slot.memberIds.isEmpty,
      runningSessions: slot.memberIds.fold(
        0,
        (total, id) => total + (runningSessions[id] ?? 0),
      ),
      total: slot.memberIds.length,
      paletteIndex: authorPaletteIndex(slot.id, const []),
    );
    if (searching) {
      return base.copyWith(isVisible: members.isNotEmpty, shown: members);
    }
    // Cerrado es cerrado, aunque adentro esté lo que tenés abierto: no asoma
    // ninguna fila, y el encabezado queda marcado como seleccionado.
    if (slot.collapsed) {
      return base.copyWith(holdsSelection: slot.memberIds.contains(selectedId));
    }
    if (members.length <= bandPreviewSize ||
        isSectionOpen(_bandAllKey(slot.id))) {
      return base.copyWith(shown: members);
    }
    final shown = [
      for (final (index, id) in members.indexed)
        if (index < bandPreviewSize ||
            id == selectedId ||
            (runningSessions[id] ?? 0) > 0)
          id,
    ];
    return base.copyWith(shown: shown, hidden: members.length - shown.length);
  }

  /// Los lugares de la sección que se dibujan con la búsqueda puesta: los
  /// grupos siempre (cada uno decide si se ve) y los sueltos que coinciden.
  List<SidebarSlot> visibleSlotsFor(
    SidebarSectionKind kind,
    Iterable<String> presentIds,
    Set<String> visibleIds,
  ) => [
    for (final slot in slotsFor(kind, presentIds))
      if (slot is! SidebarItemSlot || visibleIds.contains(slot.itemId)) slot,
  ];

  /// Si lo abierto está adentro del grupo.
  bool groupContains(SidebarGroupSlot slot, String? selectedId) =>
      slot.memberIds.contains(selectedId);

  /// Cuántos ítems del grupo están trabajando.
  int runningInGroup(SidebarGroupSlot slot, Set<String> runningIds) =>
      slot.memberIds.where(runningIds.contains).length;

  /// Los miembros que se dibujan bajo una fila de grupo: todos si está
  /// abierto, y plegado solo el abierto.
  List<String> groupMembersShown(
    SidebarGroupSlot slot, {
    required String? selectedId,
  }) => slot.collapsed
      ? [
          for (final id in slot.memberIds)
            if (id == selectedId) id,
        ]
      : slot.memberIds;

  /// Si la sección [kind] tiene algún grupo armado.
  bool hasGroups(SidebarSectionKind kind) => groupsOf(kind).isNotEmpty;

  /// ¿Está abierta la sección [key]?
  ///
  /// Plegada es el default. Antes esto era un `bool` en el `State` del widget
  /// que arrancaba en `true` y no se guardaba: Tableros y Sesiones se abrían
  /// solos al entrar a un proyecto, y encima era uno solo para toda la barra,
  /// así que cambiar de proyecto te arrastraba el del anterior.
  bool isSectionOpen(String key) => data.openSections.contains(key);

  Future<void> toggleSection(String key) async {
    final open = {...data.openSections};
    if (!open.remove(key)) open.add(key);
    updateState(data.copyWith(openSections: open));
    try {
      await _repository.saveOpenSections(open);
    } catch (error) {
      Log.e('No pude guardar qué secciones quedaron abiertas', error: error);
    }
  }

  Future<void> _store(SidebarSectionKind kind, List<SidebarSlot> slots) async {
    final layout = SidebarLayout(kind: kind, slots: slots);
    updateState(data.copyWith(layouts: {...data.layouts, kind: layout}));
    try {
      await _repository.save(data.layouts.values.toList());
    } catch (error) {
      Log.e('No pude guardar cómo quedó el sidebar', error: error);
    }
  }
}

mixin SidebarLayoutService {
  static final ReactiveNotifier<SidebarLayoutViewModel> instance =
      ReactiveNotifier<SidebarLayoutViewModel>(() => SidebarLayoutViewModel());
}
