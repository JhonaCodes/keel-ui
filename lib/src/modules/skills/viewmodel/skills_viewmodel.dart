import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/claude_stream_events.dart'
    show firstSentenceOf;
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/skills/model/skill.dart';
import 'package:keel_core/modules/skills/service/skills_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';

class SkillsViewModel extends StoreMirrorViewModel<SkillsState> {
  SkillsViewModel() : super(SkillsStore.instance);

  Future<void> get ready => SkillsStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'skills';
  static const filterGlobal = 'global';
  static const filterUnused = 'unused';
  static const filterLocked = 'locked';

  /// El frontmatter YAML con que empiezan las skills importadas de un CLI.
  static final _frontMatter = RegExp(
    r'^---\s*\n(.*?)\n---[ \t]*(\n|$)',
    dotAll: true,
  );
  static final _descriptionLine = RegExp(
    r'^description:[ \t]*(.*)$',
    multiLine: true,
  );
  static final _paragraphBreak = RegExp(r'\n\s*\n');

  /// Every skill flagged global, injected into all agents without
  /// assignment.
  List<Skill> get globalSkills => SkillsStore.instance.globalSkills;

  /// Las skills que deja ver la búsqueda y el filtro de la lista.
  List<Skill> get visibleSkills {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final skill in data.skills)
        if (view.accepts(_searchText(skill), tags: _tagsOf(skill))) skill,
    ];
  }

  int get totalCount => data.skills.length;

  bool isLocked(Skill skill) => CatalogLocksService.instance.notifier.isLocked(
    CatalogLockKind.skill,
    skill.name,
  );

  /// Los agentes que la tienen asignada, por nombre.
  List<String> agentsUsing(Skill skill) => [
    for (final profile in AgentProfilesService.instance.notifier.data.profiles)
      if (profile.skills.contains(skill.name)) profile.name,
  ];

  /// Los workflows que la piden, sueltas o requeridas por su política.
  List<String> workflowsUsing(Skill skill) {
    final workflows = WorkflowsService.instance.notifier;
    return [
      for (final workflow in workflows.data.workflows)
        if (workflows.skillsOf(workflow).contains(skill.name)) workflow.name,
    ];
  }

  /// Sin uso: ningún agente la tiene y ningún workflow la pide. Una global
  /// nunca está sin uso: la reciben todos los agentes sin asignarla.
  bool isUnused(Skill skill) =>
      !skill.isGlobal &&
      agentsUsing(skill).isEmpty &&
      workflowsUsing(skill).isEmpty;

  /// Qué hace la skill: el `description` de su frontmatter si lo trae; si
  /// no, el primer párrafo del contenido que no sea un encabezado.
  String descriptionOf(Skill skill) {
    final frontMatter = _frontMatter.firstMatch(skill.content);
    final declared = _unquoted(
      _descriptionLine.firstMatch(frontMatter?.group(1) ?? '')?.group(1) ?? '',
    );
    if (declared.isNotEmpty) return declared;
    final body = skill.content.substring(frontMatter?.end ?? 0);
    return body
            .split(_paragraphBreak)
            .map((paragraph) => paragraph.trim())
            .where((paragraph) => paragraph.isNotEmpty)
            .where((paragraph) => !paragraph.startsWith('#'))
            .firstOrNull ??
        '';
  }

  /// La primera frase de [descriptionOf], para la línea de la lista.
  String summaryOf(Skill skill) => firstSentenceOf(descriptionOf(skill));

  /// Un valor YAML de una línea sin sus comillas. Los bloques (`>`, `|`)
  /// cuentan como vacíos: la descripción sale entonces del cuerpo.
  String _unquoted(String value) {
    final trimmed = value.trim();
    return switch (trimmed) {
      '>' || '|' || '>-' || '|-' => '',
      _ when trimmed.length > 1 && _isQuoted(trimmed) => trimmed.substring(
        1,
        trimmed.length - 1,
      ),
      _ => trimmed,
    };
  }

  bool _isQuoted(String value) =>
      (value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"));

  Set<String> _tagsOf(Skill skill) => {
    if (skill.isGlobal) filterGlobal,
    if (isUnused(skill)) filterUnused,
    if (isLocked(skill)) filterLocked,
  };

  String _searchText(Skill skill) =>
      [skill.name, descriptionOf(skill)].join(' ');

  String? createSkill({
    required String name,
    required String content,
    bool isGlobal = false,
  }) => SkillsStore.instance.createSkill(
    name: name,
    content: content,
    isGlobal: isGlobal,
  );

  String? updateSkill(
    String id, {
    required String name,
    required String content,
    bool? isGlobal,
  }) => SkillsStore.instance.updateSkill(
    id,
    name: name,
    content: content,
    isGlobal: isGlobal,
  );

  Future<void> syncReservedSkillContent(String name, String content) =>
      SkillsStore.instance.syncReservedSkillContent(name, content);

  void deleteSkill(String id) => SkillsStore.instance.deleteSkill(id);
}

mixin SkillsService {
  static final ReactiveNotifier<SkillsViewModel> instance =
      ReactiveNotifier<SkillsViewModel>(() => SkillsViewModel());
}
