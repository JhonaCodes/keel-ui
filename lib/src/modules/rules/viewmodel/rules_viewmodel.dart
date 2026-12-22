import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/claude_stream_events.dart'
    show firstSentenceOf;
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/hooks/model/hook.dart';
import 'package:keel_core/modules/rules/model/rule.dart';
import 'package:keel_core/modules/rules/service/rules_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/hooks/viewmodel/hooks_viewmodel.dart';

class RulesViewModel extends StoreMirrorViewModel<RulesState> {
  RulesViewModel() : super(RulesStore.instance);

  Future<void> get ready => RulesStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'rules';
  static const filterWithHook = 'hook';
  static const filterLocked = 'locked';

  /// Las reglas que deja ver la búsqueda y el filtro de la lista.
  List<Rule> get visibleRules {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final rule in data.rules)
        if (view.accepts(_searchText(rule), tags: _tagsOf(rule))) rule,
    ];
  }

  int get totalCount => data.rules.length;

  bool isLocked(Rule rule) => CatalogLocksService.instance.notifier.isLocked(
    CatalogLockKind.rule,
    rule.name,
  );

  /// Los hooks activos que hacen cumplir esta regla. Es la respuesta a «¿esto
  /// se cumple, o se pide?»: una regla sola depende de que el modelo
  /// obedezca; con un hook detrás, no.
  List<Hook> enforcersOf(Rule rule) => [
    for (final hook in HooksService.instance.notifier.data.hooks)
      if (hook.enabled && hook.enforces.contains(rule.name)) hook,
  ];

  /// Los agentes que la tienen asignada, por nombre.
  List<String> agentsWith(Rule rule) => [
    for (final profile in AgentProfilesService.instance.notifier.data.profiles)
      if (profile.rules.contains(rule.name)) profile.name,
  ];

  /// La primera frase del contenido, para la línea de la lista.
  String summaryOf(Rule rule) => rule.description.isEmpty
      ? firstSentenceOf(rule.content)
      : rule.description;

  Set<String> _tagsOf(Rule rule) => {
    if (enforcersOf(rule).isNotEmpty) filterWithHook,
    if (isLocked(rule)) filterLocked,
  };

  String _searchText(Rule rule) => [rule.name, rule.content].join(' ');

  String? createRule({
    required String name,
    required String content,
    RuleActivation activation = RuleActivation.always,
    String description = '',
    List<String> globs = const [],
  }) => RulesStore.instance.createRule(
    name: name,
    content: content,
    activation: activation,
    description: description,
    globs: globs,
  );

  String? updateRule(
    String id, {
    required String name,
    required String content,
    RuleActivation? activation,
    String? description,
    List<String>? globs,
  }) => RulesStore.instance.updateRule(
    id,
    name: name,
    content: content,
    activation: activation,
    description: description,
    globs: globs,
  );

  void deleteRule(String id) => RulesStore.instance.deleteRule(id);
}

mixin RulesService {
  static final ReactiveNotifier<RulesViewModel> instance =
      ReactiveNotifier<RulesViewModel>(() => RulesViewModel());
}
