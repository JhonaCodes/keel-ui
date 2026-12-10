/// Un agente como se lo identifica en el hilo: su sigla y su color, en la
/// barra de equipo y en el encabezado de su paso.
///
/// [paletteIndex] es la ranura de `kProjectMemberPalette` (ver
/// `authorPaletteIndex`). Transitorio: no se serializa.
class ThreadAgentBadge {
  const ThreadAgentBadge({
    required this.profileId,
    required this.name,
    required this.initials,
    required this.paletteIndex,
    this.role = '',
  });

  final String profileId;
  final String name;

  /// Dos letras en mayúscula, del último tramo del nombre.
  final String initials;
  final int paletteIndex;

  /// El puesto del perfil («auditor», «e2e»); vacío si no tiene.
  final String role;

  ThreadAgentBadge copyWith({
    String? profileId,
    String? name,
    String? initials,
    int? paletteIndex,
    String? role,
  }) => ThreadAgentBadge(
    profileId: profileId ?? this.profileId,
    name: name ?? this.name,
    initials: initials ?? this.initials,
    paletteIndex: paletteIndex ?? this.paletteIndex,
    role: role ?? this.role,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadAgentBadge &&
          profileId == other.profileId &&
          name == other.name &&
          initials == other.initials &&
          paletteIndex == other.paletteIndex &&
          role == other.role;

  @override
  int get hashCode =>
      Object.hash(profileId, name, initials, paletteIndex, role);
}
