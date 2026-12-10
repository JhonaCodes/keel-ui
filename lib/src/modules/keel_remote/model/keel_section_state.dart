import 'package:keel_ui/src/modules/keel_remote/model/keel_section.dart';

/// Qué parte de la sección Keel está abierta, lo que su menú avisa sin
/// tener que entrar, y los pedidos de abrirla desde afuera del panel (el
/// aviso de una aprobación, la notificación de macOS).
///
/// Estado transitorio de la pantalla: nunca se guarda ni viaja, así que no
/// lleva `toJson` ni `fromJson`.
class KeelSectionState {
  const KeelSectionState({
    this.section = KeelSection.approvals,
    this.pendingApprovals = 0,
    this.machines = 0,
    this.isNodeOn = false,
    this.openRequest = 0,
  });

  final KeelSection section;

  /// Las aprobaciones esperando, de todas las máquinas.
  final int pendingApprovals;

  /// Las máquinas que keel-api lista.
  final int machines;

  /// Esta máquina está conectada como nodo.
  final bool isNodeOn;

  /// Sube cada vez que algo pide abrir la sección: la barra lateral lo ve
  /// cambiar y abre el panel. Es un número, no un callback, para que el
  /// estado no cargue nada de la UI.
  final int openRequest;

  KeelSectionState copyWith({
    KeelSection? section,
    int? pendingApprovals,
    int? machines,
    bool? isNodeOn,
    int? openRequest,
  }) => KeelSectionState(
    section: section ?? this.section,
    pendingApprovals: pendingApprovals ?? this.pendingApprovals,
    machines: machines ?? this.machines,
    isNodeOn: isNodeOn ?? this.isNodeOn,
    openRequest: openRequest ?? this.openRequest,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeelSectionState &&
          section == other.section &&
          pendingApprovals == other.pendingApprovals &&
          machines == other.machines &&
          isNodeOn == other.isNodeOn &&
          openRequest == other.openRequest;

  @override
  int get hashCode =>
      Object.hash(section, pendingApprovals, machines, isNodeOn, openRequest);
}
