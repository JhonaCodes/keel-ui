import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/memory/model/project_memory.dart';
import 'package:keel_core/modules/memory/service/memories_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';

/// What each project remembers, for the screen that shows and edits it.
class MemoriesViewModel extends StoreMirrorViewModel<MemoriesState> {
  MemoriesViewModel() : super(MemoriesStore.instance);

  /// The key of a project's list in [CatalogListService].
  static String listKeyOf(String projectId) => 'memory:$projectId';

  List<ProjectMemory> memoriesOf(String projectId) =>
      MemoriesStore.instance.memoriesOf(projectId);

  /// The ones the search and the kind filter let through.
  List<ProjectMemory> visibleOf(String projectId) {
    final view = CatalogListService.instance.notifier.viewOf(
      listKeyOf(projectId),
    );
    return [
      for (final memory in memoriesOf(projectId))
        if (view.accepts(
          [memory.name, memory.description, memory.content].join(' '),
          tags: {memory.kind.name},
        ))
          memory,
    ];
  }

  /// Saves the form: a new memory of [projectId], or the edit of [initial].
  Future<String?> save({
    required String projectId,
    required ProjectMemory? initial,
    required String name,
    required String description,
    required String content,
    required MemoryKind kind,
  }) async {
    final store = MemoriesStore.instance;
    if (initial != null) {
      return store.update(
        initial.id,
        name: name,
        description: description,
        content: content,
        kind: kind,
      );
    }
    // `remember` updates a memory of the same name, which is right for an
    // agent and would silently replace one the person did not mean to touch.
    final taken = memoriesOf(
      projectId,
    ).any((memory) => memory.name == memorySlug(name));
    if (taken) return 'Ya hay una memoria con ese nombre en el proyecto.';
    return store.remember(
      projectId: projectId,
      name: name,
      description: description,
      content: content,
      kind: kind,
    );
  }

  Future<void> forget(String id) => MemoriesStore.instance.forget(id);
}

mixin MemoriesService {
  static final ReactiveNotifier<MemoriesViewModel> instance =
      ReactiveNotifier<MemoriesViewModel>(() => MemoriesViewModel());
}
