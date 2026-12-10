import 'package:keel_ui/src/modules/settings/model/settings_section.dart';

/// Qué sección de Ajustes está abierta, y lo que el menú avisa sin tener que
/// entrar: si al catálogo para ChatGPT le falta el worker y cuántos elementos
/// hay bloqueados.
///
/// Estado transitorio de la pantalla: nunca se guarda ni viaja, así que no
/// lleva `toJson` ni `fromJson`.
class SettingsNavigationState {
  const SettingsNavigationState({
    this.section = SettingsSection.general,
    this.isChatGptWorkerMissing = false,
    this.lockedCount = 0,
  });

  final SettingsSection section;

  /// El catálogo se sirve, pero el binario del worker no existe en esta
  /// máquina: no hay comando que pegar en ChatGPT desktop.
  final bool isChatGptWorkerMissing;

  /// Elementos que bloqueó el usuario (sin contar el registro del sistema).
  final int lockedCount;

  SettingsNavigationState copyWith({
    SettingsSection? section,
    bool? isChatGptWorkerMissing,
    int? lockedCount,
  }) => SettingsNavigationState(
    section: section ?? this.section,
    isChatGptWorkerMissing:
        isChatGptWorkerMissing ?? this.isChatGptWorkerMissing,
    lockedCount: lockedCount ?? this.lockedCount,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SettingsNavigationState &&
          section == other.section &&
          isChatGptWorkerMissing == other.isChatGptWorkerMissing &&
          lockedCount == other.lockedCount;

  @override
  int get hashCode => Object.hash(section, isChatGptWorkerMissing, lockedCount);
}
