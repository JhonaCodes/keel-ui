import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section_state.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';

/// La parte abierta de la sección Keel y lo que avisa su menú.
///
/// Vive acá y no en el widget para que la sección vuelva a abrir donde
/// quedó, para que el número de aprobaciones del menú se actualice solo, y
/// para que el aviso de una aprobación o la notificación de macOS puedan
/// pedir abrirla desde fuera del Navigator ([openApprovals]).
class KeelSectionViewModel extends ViewModel<KeelSectionState> {
  KeelSectionViewModel() : super(const KeelSectionState());

  /// El menú, por grupos: lo que espera decisión, la conexión y las
  /// máquinas, el trabajo remoto y las reglas.
  static const menuGroups = <List<KeelSection>>[
    [KeelSection.approvals, KeelSection.history],
    [KeelSection.connection, KeelSection.thisMachine, KeelSection.machines],
    [
      KeelSection.tickets,
      KeelSection.remoteSessions,
      KeelSection.tasks,
      KeelSection.serverChat,
    ],
    [KeelSection.approvalRules],
  ];

  static const _sources = ['approvals', 'desktopNode', 'keelNodes'];

  ApprovalsViewModel get _approvals => ApprovalsService.instance.notifier;
  DesktopNodeViewModel get _node => DesktopNodeService.instance.notifier;
  KeelNodesViewModel get _nodes => KeelNodesService.instance.notifier;

  @override
  void init() => updateSilently(_withStatus(data));

  @override
  Future<void> setupListeners({
    List<String> currentListeners = const [],
  }) async {
    _approvals.addListener(_refreshStatus);
    _node.addListener(_refreshStatus);
    _nodes.addListener(_refreshStatus);
    await super.setupListeners(currentListeners: _sources);
  }

  @override
  Future<void> removeListeners({
    List<String> currentListeners = const [],
  }) async {
    _approvals.removeListener(_refreshStatus);
    _node.removeListener(_refreshStatus);
    _nodes.removeListener(_refreshStatus);
    await super.removeListeners(currentListeners: _sources);
  }

  void select(KeelSection section) =>
      transformState((state) => state.copyWith(section: section));

  /// Abre la sección en «Aprobaciones», esté o no el panel abierto.
  void openApprovals() => transformState(
    (state) => state.copyWith(
      section: KeelSection.approvals,
      openRequest: state.openRequest + 1,
    ),
  );

  void _refreshStatus() {
    final next = _withStatus(data);
    if (next != data) updateState(next);
  }

  KeelSectionState _withStatus(KeelSectionState state) => state.copyWith(
    pendingApprovals: _approvals.data.pendingCount,
    machines: _nodes.data.nodes.length,
    isNodeOn: _node.data.isOn,
  );
}

mixin KeelSectionService {
  static final ReactiveNotifier<KeelSectionViewModel> instance =
      ReactiveNotifier<KeelSectionViewModel>(KeelSectionViewModel.new);
}
