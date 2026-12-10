import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/modules/workflows/service/workflows_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

class WorkflowsViewModel extends StoreMirrorViewModel<WorkflowsState> {
  WorkflowsViewModel() : super(WorkflowsStore.instance);

  Future<void> get ready => WorkflowsStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'workflows';
  static const filterE2e = 'e2e';
  static const filterLocked = 'locked';

  /// Los workflows que deja ver la búsqueda y el filtro de la lista.
  List<Workflow> get visibleWorkflows {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final workflow in data.workflows)
        if (view.accepts(_searchText(workflow), tags: _tagsOf(workflow)))
          workflow,
    ];
  }

  int get totalCount => data.workflows.length;

  bool isLocked(Workflow workflow) => CatalogLocksService.instance.notifier
      .isLocked(CatalogLockKind.workflow, workflow.name);

  /// Las skills que trae el workflow: las requeridas por su política y las
  /// sueltas, sin repetidas.
  List<String> skillsOf(Workflow workflow) =>
      {...workflow.policy.requiredSkillNames, ...workflow.skillNames}.toList();

  /// Tiene e2e si pide una skill de e2e o un paso con rol de e2e. Es la
  /// regla mientras el dueño no fije otra.
  bool hasE2e(Workflow workflow) =>
      skillsOf(workflow).any((skill) => skill.contains('e2e')) ||
      workflow.capabilities.any(
        (capability) => capability.role.toLowerCase().contains('e2e'),
      );

  Set<String> _tagsOf(Workflow workflow) => {
    if (hasE2e(workflow)) filterE2e,
    if (isLocked(workflow)) filterLocked,
  };

  String _searchText(Workflow workflow) => [
    workflow.name,
    workflow.whenToApply,
    workflow.policy.resolutionRole,
    ...skillsOf(workflow),
  ].join(' ');

  String? createWorkflow({
    required String name,
    required String whenToApply,
    List<String> skillNames = const [],
    bool buildsRoadmap = false,
    WorkflowKind kind = WorkflowKind.general,
    WorkflowPolicy policy = const WorkflowPolicy(),
    List<WorkflowCapability>? capabilities,
  }) => WorkflowsStore.instance.createWorkflow(
    name: name,
    whenToApply: whenToApply,
    skillNames: skillNames,
    buildsRoadmap: buildsRoadmap,
    kind: kind,
    policy: policy,
    capabilities: capabilities,
  );

  String? updateWorkflow(
    String id, {
    required String name,
    required String whenToApply,
    List<String>? skillNames,
    bool? buildsRoadmap,
    WorkflowKind? kind,
    WorkflowPolicy? policy,
    List<WorkflowCapability>? capabilities,
  }) => WorkflowsStore.instance.updateWorkflow(
    id,
    name: name,
    whenToApply: whenToApply,
    skillNames: skillNames,
    buildsRoadmap: buildsRoadmap,
    kind: kind,
    policy: policy,
    capabilities: capabilities,
  );
}

mixin WorkflowsService {
  static final ReactiveNotifier<WorkflowsViewModel> instance =
      ReactiveNotifier<WorkflowsViewModel>(() => WorkflowsViewModel());
}
