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
  });

  final ThreadAgentBadge badge;

  /// El dueño del caso: su ficha dice «dueño» en vez del puesto.
  final bool isOwner;

  /// El hilo muestra solo lo de los miembros elegidos.
  final bool isSelected;

  /// El puesto, cuando dice algo que el nombre no dice ya.
  bool get hasRoleTag =>
      badge.role.isNotEmpty &&
      badge.role.toLowerCase() != badge.name.toLowerCase();

  ThreadCrewEntry copyWith({
    ThreadAgentBadge? badge,
    bool? isOwner,
    bool? isSelected,
  }) => ThreadCrewEntry(
    badge: badge ?? this.badge,
    isOwner: isOwner ?? this.isOwner,
    isSelected: isSelected ?? this.isSelected,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadCrewEntry &&
          badge == other.badge &&
          isOwner == other.isOwner &&
          isSelected == other.isSelected;

  @override
  int get hashCode => Object.hash(badge, isOwner, isSelected);
}
