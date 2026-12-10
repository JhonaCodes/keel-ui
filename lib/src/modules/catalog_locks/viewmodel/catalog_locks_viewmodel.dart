import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/catalog_locks/service/catalog_locks_store.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';

export 'package:keel_core/modules/catalog_locks/service/catalog_locks_store.dart'
    show kCatalogLockRegistryName;

class CatalogLocksViewModel extends StoreMirrorViewModel<CatalogLocksState> {
  CatalogLocksViewModel() : super(CatalogLocksStore.instance);

  Future<void> get ready => CatalogLocksStore.instance.ready;

  bool isLocked(CatalogLockKind kind, String name) =>
      CatalogLocksStore.instance.isLocked(kind, name);

  Map<CatalogLockKind, List<CatalogLock>> get locksByKind =>
      CatalogLocksStore.instance.locksByKind;

  List<CatalogLock> get userLocks => CatalogLocksStore.instance.userLocks;

  /// La clave de la lista en [CatalogListService]. Los filtros por tipo
  /// usan el alias del tipo (`skill`, `workflow`…); el del registro fijo es
  /// [filterSystem].
  static const listKey = 'catalog_locks';
  static const filterSystem = 'system';

  /// Los tipos que tienen algo bloqueado, en el orden del enum: son las
  /// fichas de filtro que tiene sentido mostrar.
  List<CatalogLockKind> get lockedKinds => locksByKind.keys.toList();

  /// Los candados que deja ver la búsqueda y el filtro, agrupados por tipo.
  /// Un tipo sin candados visibles no aparece.
  Map<CatalogLockKind, List<CatalogLock>> get visibleLocksByKind {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return {
      for (final group in locksByKind.entries)
        if (group.value.where(
              (lock) => view.accepts(lock.name, tags: {lock.kind.alias}),
            )
            case final locks when locks.isNotEmpty)
          group.key: locks.toList(),
    };
  }

  /// Si se ve la fila fija del registro de candados.
  bool get showsSystem => CatalogListService.instance.notifier
      .viewOf(listKey)
      .accepts(
        '$kCatalogLockRegistryName ${CatalogLockKind.lockRegistry.alias}',
        tags: const {filterSystem},
      );

  int get visibleCount =>
      visibleLocksByKind.values.fold(
        0,
        (total, locks) => total + locks.length,
      ) +
      (showsSystem ? 1 : 0);

  /// Los del usuario más el registro fijo.
  int get totalCount => userLocks.length + 1;

  Future<void> setLocked(
    CatalogLockKind kind,
    String name, {
    required bool locked,
  }) => CatalogLocksStore.instance.setLocked(kind, name, locked: locked);

  Future<void> rename(
    CatalogLockKind kind, {
    required String from,
    required String to,
  }) => CatalogLocksStore.instance.rename(kind, from: from, to: to);
}

mixin CatalogLocksService {
  static final ReactiveNotifier<CatalogLocksViewModel> instance =
      ReactiveNotifier<CatalogLocksViewModel>(() => CatalogLocksViewModel());
}
