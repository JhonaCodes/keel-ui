import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/hooks/model/hook.dart';
import 'package:keel_core/modules/hooks/model/hook_event.dart';
import 'package:keel_core/modules/hooks/service/hooks_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

export 'package:keel_core/modules/hooks/model/hook.dart' show HooksState;

/// Thin mirror over [HooksStore] (keel_core): the real catalog, validation
/// and cross-reference logic lives there so keel-server can run
/// it without Flutter.
class HooksViewModel extends StoreMirrorViewModel<HooksState> {
  HooksViewModel() : super(HooksStore.instance);

  Future<void> get ready => HooksStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'hooks';
  static const filterActive = 'active';
  static const filterPaused = 'paused';
  static const filterGlobal = 'global';

  /// Los hooks que deja ver la búsqueda y el filtro de la lista.
  List<Hook> get visibleHooks {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final hook in data.hooks)
        if (view.accepts(_searchText(hook), tags: _tagsOf(hook))) hook,
    ];
  }

  int get totalCount => data.hooks.length;

  bool isLocked(Hook hook) => CatalogLocksService.instance.notifier.isLocked(
    CatalogLockKind.hook,
    hook.name,
  );

  Set<String> _tagsOf(Hook hook) => {
    if (hook.enabled) filterActive else filterPaused,
    if (hook.isGlobal) filterGlobal,
  };

  String _searchText(Hook hook) => [
    hook.name,
    hook.description,
    hook.event.alias,
    hook.event.label,
    hook.matcher,
    switch (hook.body) {
      HookCommand(:final command) => command,
      HookToolRef(:final toolName) => toolName,
    },
    ...hook.enforces,
  ].join(' ');

  List<Hook> hooksByNames(Iterable<String> names) =>
      HooksStore.instance.hooksByNames(names);

  Hook? hookByName(String name) => HooksStore.instance.hookByName(name);

  List<Hook> get globalHooks => HooksStore.instance.globalHooks;

  String? createHook({
    required String name,
    required String description,
    required HookEvent event,
    required HookBody body,
    String matcher = '',
    int timeoutSeconds = kDefaultHookTimeoutSeconds,
    List<String> enforces = const [],
    bool isGlobal = false,
    bool enabled = true,
  }) => HooksStore.instance.createHook(
    name: name,
    description: description,
    event: event,
    body: body,
    matcher: matcher,
    timeoutSeconds: timeoutSeconds,
    enforces: enforces,
    isGlobal: isGlobal,
    enabled: enabled,
  );

  String? updateHook(
    String id, {
    required String name,
    required String description,
    required HookEvent event,
    required HookBody body,
    String matcher = '',
    int timeoutSeconds = kDefaultHookTimeoutSeconds,
    List<String>? enforces,
    bool? isGlobal,
    bool? enabled,
  }) => HooksStore.instance.updateHook(
    id,
    name: name,
    description: description,
    event: event,
    body: body,
    matcher: matcher,
    timeoutSeconds: timeoutSeconds,
    enforces: enforces,
    isGlobal: isGlobal,
    enabled: enabled,
  );

  String? setEnabled(String id, bool enabled) =>
      HooksStore.instance.setEnabled(id, enabled);

  ({int profiles, int projects}) assignmentsOf(String hookName) =>
      HooksStore.instance.assignmentsOf(hookName);

  void deleteHook(String id) => HooksStore.instance.deleteHook(id);
}

mixin HooksService {
  static final ReactiveNotifier<HooksViewModel> instance =
      ReactiveNotifier<HooksViewModel>(() => HooksViewModel());
}
