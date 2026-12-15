import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/catalog_bridge/catalog_bridge.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/model/settings_navigation_state.dart';
import 'package:keel_ui/src/modules/settings/model/settings_section.dart';

/// La sección abierta de Ajustes y el estado que muestra su menú.
///
/// Vive acá y no en el widget para que Ajustes vuelva a abrir donde quedó,
/// y para que el aviso del menú («sin worker», cuántos bloqueados) se
/// actualice solo cuando cambia lo que lo origina.
class SettingsNavigationViewModel extends ViewModel<SettingsNavigationState> {
  SettingsNavigationViewModel() : super(const SettingsNavigationState());

  /// El menú, por grupos: lo de la app, lo que se conecta desde afuera y lo
  /// que cuida el sistema.
  static const menuGroups = <List<SettingsSection>>[
    [
      SettingsSection.general,
      SettingsSection.agents,
      SettingsSection.codex,
      SettingsSection.laya,
      SettingsSection.rea,
    ],
    [SettingsSection.jobsApi, SettingsSection.chatGpt, SettingsSection.gptMcp],
    [SettingsSection.backup, SettingsSection.locks, SettingsSection.about],
  ];

  static const _sources = ['catalogBridge', 'catalogLocks'];

  @override
  void init() => updateSilently(_withStatus(data));

  @override
  Future<void> setupListeners({
    List<String> currentListeners = const [],
  }) async {
    CatalogBridgeService.instance.notifier.addListener(_refreshStatus);
    CatalogLocksService.instance.notifier.addListener(_refreshStatus);
    await super.setupListeners(currentListeners: _sources);
  }

  @override
  Future<void> removeListeners({
    List<String> currentListeners = const [],
  }) async {
    CatalogBridgeService.instance.notifier.removeListener(_refreshStatus);
    CatalogLocksService.instance.notifier.removeListener(_refreshStatus);
    await super.removeListeners(currentListeners: _sources);
  }

  void select(SettingsSection section) =>
      updateState(data.copyWith(section: section));

  void _refreshStatus() => updateState(_withStatus(data));

  SettingsNavigationState _withStatus(SettingsNavigationState state) {
    final bridge = CatalogBridgeService.instance.notifier.data;
    return state.copyWith(
      isChatGptWorkerMissing: bridge.isServing && !bridge.command.isResolved,
      lockedCount: CatalogLocksService.instance.notifier.userLocks.length,
    );
  }
}

mixin SettingsNavigationService {
  static final ReactiveNotifier<SettingsNavigationViewModel> instance =
      ReactiveNotifier<SettingsNavigationViewModel>(
        SettingsNavigationViewModel.new,
      );
}
