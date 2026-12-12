import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/integrations/rea/rea.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/modules/workflows/service/workflows_store.dart';
import 'package:keel_ui/src/modules/rea/model/rea_state.dart';

/// La sección «Rea»: el catálogo de tools compilado en keel_core, el flujo
/// del workflow `rea` (que el usuario puede editar en Procesos) y si el
/// servidor ya arrancó.
///
/// Sigue al store de workflows: si el usuario cambia el flujo, el panel lo
/// muestra sin reabrirse.
class ReaViewModel extends ViewModel<ReaState> {
  ReaViewModel() : super(const ReaState());

  StreamSubscription<WorkflowsState>? _workflows;

  @override
  void init() {
    updateSilently(_snapshot());
    _workflows = WorkflowsStore.instance.changes.listen((_) => refresh());
  }

  @override
  void dispose() {
    unawaited(_workflows?.cancel());
    super.dispose();
  }

  /// Relee el estado: el servidor arranca perezoso, con el primer turno que
  /// lo pide.
  void refresh() {
    final next = _snapshot();
    if (next != data) updateState(next);
  }

  List<ReaToolInfo> get availableTools => [
    for (final tool in data.tools)
      if (tool.isAvailable) tool,
  ];

  List<ReaToolInfo> get pendingTools => [
    for (final tool in data.tools)
      if (!tool.isAvailable) tool,
  ];

  int get availableCount => availableTools.length;

  int get pendingCount => pendingTools.length;

  ReaState _snapshot() {
    final workflow = WorkflowsStore.instance.data.workflows
        .where((item) => item.name == kReaWorkflowName)
        .firstOrNull;
    return ReaState(
      tools: kReaToolCatalog,
      serverRunning: ReaMcpServer.isRunning,
      workflowSeeded: workflow != null,
      workflowNodes: workflow == null ? const [] : _nodesOf(workflow),
    );
  }

  static List<ReaFlowNode> _nodesOf(Workflow workflow) {
    final titles = {
      for (final capability in workflow.capabilities)
        capability.id: capability.title,
    };
    return [
      for (final capability in workflow.capabilities)
        ReaFlowNode(
          id: capability.id,
          title: capability.title,
          dependsOn: [
            for (final id in capability.dependencyIds) titles[id] ?? id,
          ],
          usesRea: capability.mcpServers.contains(kReaMcpServerKey),
        ),
    ];
  }
}

mixin ReaService {
  static final ReactiveNotifier<ReaViewModel> instance =
      ReactiveNotifier<ReaViewModel>(ReaViewModel.new);
}
