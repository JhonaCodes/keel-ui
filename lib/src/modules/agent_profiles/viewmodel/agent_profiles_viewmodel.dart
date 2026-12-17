import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agent_profiles/service/agent_profiles_store.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

export 'package:keel_core/modules/agent_profiles/model/agent_profile.dart'
    show AgentProfilesState;

/// Thin mirror over [AgentProfilesStore] (keel_core): the real catalog,
/// validation and hook-assignment logic lives there so a future headless
/// CLI can run it without Flutter.
class AgentProfilesViewModel extends StoreMirrorViewModel<AgentProfilesState> {
  AgentProfilesViewModel() : super(AgentProfilesStore.instance);

  Future<void> get ready => AgentProfilesStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'agents';
  static const filterE2e = 'e2e';
  static const filterLocked = 'locked';

  /// Los perfiles de la lista: todos menos el de Keel AI. Su systemPrompt es
  /// mecanismo de la app que se vuelve a sincronizar en cada arranque (ver
  /// `seedKeelAi`), así que una edición hecha desde el formulario se
  /// revertiría sola en el próximo inicio sin ninguna explicación.
  List<AgentProfile> get listedProfiles => [
    for (final profile in data.profiles)
      if (profile.name != kKeelAiHandle) profile,
  ];

  /// Los perfiles que deja ver la búsqueda y el filtro de la lista.
  List<AgentProfile> get visibleProfiles {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final profile in listedProfiles)
        if (view.accepts(_searchText(profile), tags: _tagsOf(profile))) profile,
    ];
  }

  int get totalCount => listedProfiles.length;

  bool isLocked(AgentProfile profile) => CatalogLocksService.instance.notifier
      .isLocked(CatalogLockKind.agent, profile.name);

  /// Tiene e2e si su rol o alguna de sus skills es de e2e: la misma regla
  /// que usan los workflows, mientras el dueño no fije otra.
  bool hasE2e(AgentProfile profile) =>
      profile.role.toLowerCase().contains('e2e') ||
      profile.skills.any((skill) => skill.contains('e2e'));

  Set<String> _tagsOf(AgentProfile profile) => {
    if (hasE2e(profile)) filterE2e,
    if (isLocked(profile)) filterLocked,
  };

  String _searchText(AgentProfile profile) => [
    profile.name,
    profile.role,
    ...profile.skills,
    ...profile.rules,
  ].join(' ');

  String? createProfile({
    required String name,
    required String role,
    required String systemPrompt,
    required List<String> skills,
    required List<String> rules,
    required String model,
    required String effort,
    List<String> hooks = const [],
    List<String> tools = const [],
    List<String> mcpServers = const [],
    List<String> knowledgeBaseNames = const [],
    bool canManageSystem = false,
    AgentProvider provider = AgentProvider.claude,
    List<AgentEngine> fallbackEngines = const [],
    String? createdByProfileId,
  }) => AgentProfilesStore.instance.createProfile(
    name: name,
    role: role,
    systemPrompt: systemPrompt,
    skills: skills,
    rules: rules,
    model: model,
    effort: effort,
    hooks: hooks,
    tools: tools,
    mcpServers: mcpServers,
    knowledgeBaseNames: knowledgeBaseNames,
    canManageSystem: canManageSystem,
    provider: provider,
    fallbackEngines: fallbackEngines,
    createdByProfileId: createdByProfileId,
  );

  String? updateProfile(
    String id, {
    required String name,
    required String role,
    required String systemPrompt,
    required List<String> skills,
    required List<String> rules,
    required String model,
    required String effort,
    List<String>? hooks,
    List<String>? tools,
    List<String>? mcpServers,
    List<String>? knowledgeBaseNames,
    bool? canManageSystem,
    AgentProvider? provider,
    List<AgentEngine>? fallbackEngines,
  }) => AgentProfilesStore.instance.updateProfile(
    id,
    name: name,
    role: role,
    systemPrompt: systemPrompt,
    skills: skills,
    rules: rules,
    model: model,
    effort: effort,
    hooks: hooks,
    tools: tools,
    mcpServers: mcpServers,
    knowledgeBaseNames: knowledgeBaseNames,
    canManageSystem: canManageSystem,
    provider: provider,
    fallbackEngines: fallbackEngines,
  );

  bool keelAiUsesMcpServer(String serverName) =>
      AgentProfilesStore.instance.keelAiUsesMcpServer(serverName);

  void setKeelAiMcpServer(String serverName, {required bool enabled}) =>
      AgentProfilesStore.instance.setKeelAiMcpServer(
        serverName,
        enabled: enabled,
      );

  void renameHook(String from, String to) =>
      AgentProfilesStore.instance.renameHook(from, to);

  int detachHook(String hookName) =>
      AgentProfilesStore.instance.detachHook(hookName);

  void deleteProfile(String id) =>
      AgentProfilesStore.instance.deleteProfile(id);

  Future<void> seedReservedProfile(AgentProfile profile) =>
      AgentProfilesStore.instance.seedReservedProfile(profile);

  Future<void> syncReservedProfilePrompt(String id, String systemPrompt) =>
      AgentProfilesStore.instance.syncReservedProfilePrompt(id, systemPrompt);
}

mixin AgentProfilesService {
  static final ReactiveNotifier<AgentProfilesViewModel> instance =
      ReactiveNotifier<AgentProfilesViewModel>(() => AgentProfilesViewModel());
}
