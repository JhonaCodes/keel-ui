import 'package:keel_core/shared/collection_equality.dart';

/// Lo que el usuario hizo con la lista del plan, por sesión: qué grupos de
/// ticket abrió o plegó a mano y qué tarea tiene abierta en el detalle.
///
/// Transitorio: vive mientras la app está abierta y no se serializa.
class SessionPlanState {
  const SessionPlanState({this.expanded = const {}, this.selected = const {}});

  /// Sesión → ticket → abierto. Un grupo que no está acá sigue la regla de
  /// siempre: abierto si tiene la tarea que corre o la que sigue.
  final Map<String, Map<String, bool>> expanded;

  /// Sesión → id del punto abierto en el detalle.
  final Map<String, String> selected;

  bool? isExpanded(String sessionId, String ticketKey) =>
      expanded[sessionId]?[ticketKey];

  String? selectedOf(String sessionId) => selected[sessionId];

  SessionPlanState withExpanded(
    String sessionId,
    String ticketKey,
    bool isOpen,
  ) => copyWith(
    expanded: {
      ...expanded,
      sessionId: {...?expanded[sessionId], ticketKey: isOpen},
    },
  );

  SessionPlanState withSelected(String sessionId, String itemId) =>
      copyWith(selected: {...selected, sessionId: itemId});

  SessionPlanState withoutSelected(String sessionId) => copyWith(
    selected: {
      for (final entry in selected.entries)
        if (entry.key != sessionId) entry.key: entry.value,
    },
  );

  SessionPlanState copyWith({
    Map<String, Map<String, bool>>? expanded,
    Map<String, String>? selected,
  }) => SessionPlanState(
    expanded: expanded ?? this.expanded,
    selected: selected ?? this.selected,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionPlanState &&
          expanded.length == other.expanded.length &&
          expanded.entries.every(
            (entry) =>
                CollectionEquality.map(entry.value, other.expanded[entry.key]),
          ) &&
          CollectionEquality.map(selected, other.selected);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(
      expanded.entries.map(
        (entry) => Object.hash(
          entry.key,
          Object.hashAllUnordered(
            entry.value.entries.map(
              (open) => Object.hash(open.key, open.value),
            ),
          ),
        ),
      ),
    ),
    Object.hashAllUnordered(
      selected.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );
}
