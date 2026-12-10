import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/claude_stream_events.dart'
    show firstSentenceOf;
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/hooks/model/hook.dart';
import 'package:keel_core/modules/tools/model/tool.dart';
import 'package:keel_core/modules/tools/service/tools_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/hooks/viewmodel/hooks_viewmodel.dart';

/// Mirror delgado de [ToolsStore] (keel_core): toda la lógica real vive ahí.
class ToolsViewModel extends StoreMirrorViewModel<ToolsState> {
  ToolsViewModel() : super(ToolsStore.instance);

  /// Resolves once the persisted catalog has loaded into [data]. Anything
  /// that checks "does this tool exist" outside a widget (e.g. a Keel AI
  /// `create_tool` call landing right after startup) must await this first —
  /// checking against an empty in-flight list would insert a duplicate the
  /// moment the real load lands.
  Future<void> get ready => ToolsStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y el filtro de bloqueadas.
  /// Los otros filtros son los runtimes: su id es [ToolRuntime.alias].
  static const listKey = 'tools';
  static const filterLocked = 'locked';

  /// Las tools que deja ver la búsqueda y el filtro de la lista.
  List<Tool> get visibleTools {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final tool in data.tools)
        if (view.accepts(_searchText(tool), tags: _tagsOf(tool))) tool,
    ];
  }

  int get totalCount => data.tools.length;

  bool isLocked(Tool tool) => CatalogLocksService.instance.notifier.isLocked(
    CatalogLockKind.tool,
    tool.name,
  );

  /// Los agentes que la tienen asignada, por nombre.
  List<String> agentsUsing(Tool tool) => [
    for (final profile in AgentProfilesService.instance.notifier.data.profiles)
      if (profile.tools.contains(tool.name)) profile.name,
  ];

  /// Los hooks cuyo cuerpo es esta tool, por nombre.
  List<String> hooksUsing(Tool tool) => [
    for (final hook in HooksService.instance.notifier.data.hooks)
      if (hook.body case HookToolRef(
        :final toolName,
      ) when toolName == tool.name)
        hook.name,
  ];

  /// La primera frase de la descripción, para la línea de la lista.
  String summaryOf(Tool tool) => firstSentenceOf(tool.description);

  Set<String> _tagsOf(Tool tool) => {
    tool.runtime.alias,
    if (isLocked(tool)) filterLocked,
  };

  String _searchText(Tool tool) =>
      [tool.name, tool.description, tool.runtime.label].join(' ');

  /// The subset of the catalog whose names appear in [names], in catalog
  /// order. Names that don't resolve are silently skipped — a profile can
  /// reference a tool that was deleted afterwards.
  List<Tool> toolsByNames(List<String> names) =>
      ToolsStore.instance.toolsByNames(names);

  /// Registers a new tool. Returns a user-facing error message on failure
  /// (invalid fields or duplicate name), or null on success.
  String? createTool({
    required String name,
    required String description,
    required ToolRuntime runtime,
    required String code,
    required int timeoutSeconds,
    List<String> secretNames = const [],
  }) => ToolsStore.instance.createTool(
    name: name,
    description: description,
    runtime: runtime,
    code: code,
    timeoutSeconds: timeoutSeconds,
    secretNames: secretNames,
  );

  /// Updates an existing tool. Returns a user-facing error message on
  /// failure (invalid fields or duplicate name), or null on success.
  String? updateTool(
    String id, {
    required String name,
    required String description,
    required ToolRuntime runtime,
    required String code,
    required int timeoutSeconds,
    List<String>? secretNames,
  }) => ToolsStore.instance.updateTool(
    id,
    name: name,
    description: description,
    runtime: runtime,
    code: code,
    timeoutSeconds: timeoutSeconds,
    secretNames: secretNames,
  );

  void deleteTool(String id) => ToolsStore.instance.deleteTool(id);
}

mixin ToolsService {
  static final ReactiveNotifier<ToolsViewModel> instance =
      ReactiveNotifier<ToolsViewModel>(() => ToolsViewModel());
}
