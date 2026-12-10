import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';

/// Un miembro en la barra de equipo de la sesión: su sigla, si es el dueño
/// del caso y si el hilo está acotado a él.
///
/// Transitorio: no se serializa.
class ThreadCrewEntry {
  const ThreadCrewEntry({
    required this.badge,
    this.isOwner = false,
    this.isSelected = false,
    this.hasTakenPart = false,
  });

  final ThreadAgentBadge badge;

  /// El dueño del caso: su ficha dice «dueño» en vez del puesto.
  final bool isOwner;

  /// El hilo muestra solo lo de los miembros elegidos.
  final bool isSelected;

  /// Habló en esta sesión (o lanzó un subagente): los que no, van solo en
  /// el panel del equipo, no en la línea.
  final bool hasTakenPart;

  /// El puesto, cuando dice algo que el nombre no dice ya.
  bool get hasRoleTag =>
      badge.role.isNotEmpty &&
      badge.role.toLowerCase() != badge.name.toLowerCase();

  ThreadCrewEntry copyWith({
    ThreadAgentBadge? badge,
    bool? isOwner,
    bool? isSelected,
    bool? hasTakenPart,
  }) => ThreadCrewEntry(
    badge: badge ?? this.badge,
    isOwner: isOwner ?? this.isOwner,
    isSelected: isSelected ?? this.isSelected,
    hasTakenPart: hasTakenPart ?? this.hasTakenPart,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadCrewEntry &&
          badge == other.badge &&
          isOwner == other.isOwner &&
          isSelected == other.isSelected &&
          hasTakenPart == other.hasTakenPart;

  @override
  int get hashCode => Object.hash(badge, isOwner, isSelected, hasTakenPart);
}

/// La línea del equipo: el dueño, quienes participaron y los elegidos en el
/// filtro. Un proyecto con 29 agentes no puede ocupar media pantalla.
extension ThreadCrewLine on List<ThreadCrewEntry> {
  List<ThreadCrewEntry> get inLine => [
    for (final entry in this)
      if (entry.isOwner || entry.hasTakenPart || entry.isSelected) entry,
  ];
}
