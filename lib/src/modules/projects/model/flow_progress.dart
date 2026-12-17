import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/projects/model/resolution_finding.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/shared/collection_equality.dart';

/// Cómo está un paso del flujo, ya resuelto contra el grafo del caso.
enum FlowStepState { done, current, pending, blocked, available, notRequired }

/// En qué anda el flujo entero.
enum FlowPhase { running, waiting, idle, finished }

/// Un paso del flujo con todo lo que el panel muestra, calculado por
/// [ProjectsViewModel.flowProgressOf]. Transitorio: no se serializa.
class FlowStep {
  const FlowStep({
    required this.capability,
    required this.nodeKind,
    required this.state,
    required this.owner,
    required this.engines,
    required this.isTuned,
    required this.consultedNames,
    required this.findings,
    required this.gates,
    required this.coverageResolved,
    required this.coverageTotal,
    required this.canEdit,
    required this.canApprove,
    required this.recovering,
    required this.isLast,
  });

  final WorkflowCapability capability;

  /// El tipo del nodo del grafo, para titular los pasos sin título propio.
  final WorkNodeKind? nodeKind;
  final FlowStepState state;
  final AgentProfile? owner;

  /// The owner on each engine this step runs on, in the order they are
  /// tried: the step's own chain or the member's as the project tunes it.
  /// Empty when no member owns the step.
  final List<AgentProfile> engines;

  /// The project or the step changes the engines the agent has.
  final bool isTuned;
  final List<String> consultedNames;
  final List<ResolutionFinding> findings;
  final List<String> gates;

  /// Cobertura de migración: cuántas áreas resueltas de cuántas. Cero de
  /// cero cuando el paso no lleva matriz.
  final int coverageResolved;
  final int coverageTotal;

  /// Se puede reasignar o ajustar: no está corriendo ni terminó.
  final bool canEdit;

  /// Es una aprobación manual pausada esperándote.
  final bool canApprove;

  /// Está corriendo y arrastra fallas: la autorrecuperación lo atiende.
  final bool recovering;
  final bool isLast;

  bool get hasCoverage => coverageTotal > 0;

  /// The engine the turn starts on.
  AgentProfile? get engine => engines.firstOrNull;

  /// The engines that take the turn over when the provider before fails.
  List<AgentProfile> get fallbacks => engines.skip(1).toList();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowStep &&
          capability == other.capability &&
          nodeKind == other.nodeKind &&
          state == other.state &&
          owner == other.owner &&
          CollectionEquality.list(engines, other.engines) &&
          isTuned == other.isTuned &&
          CollectionEquality.list(consultedNames, other.consultedNames) &&
          CollectionEquality.list(findings, other.findings) &&
          CollectionEquality.list(gates, other.gates) &&
          coverageResolved == other.coverageResolved &&
          coverageTotal == other.coverageTotal &&
          canEdit == other.canEdit &&
          canApprove == other.canApprove &&
          recovering == other.recovering &&
          isLast == other.isLast;

  @override
  int get hashCode => Object.hash(
    capability,
    nodeKind,
    state,
    owner,
    Object.hashAll(engines),
    isTuned,
    Object.hashAll(consultedNames),
    Object.hashAll(findings),
    Object.hashAll(gates),
    coverageResolved,
    coverageTotal,
    canEdit,
    canApprove,
    recovering,
    isLast,
  );
}

/// Un requisito del caso (skill, regla o base de conocimiento).
class FlowRequirement {
  const FlowRequirement({
    required this.name,
    required this.required,
    required this.missing,
    required this.removable,
  });

  final String name;

  /// Lo exige el workflow: no se puede quitar desde el proyecto.
  final bool required;

  /// Falta en el catálogo y bloquea el preflight.
  final bool missing;

  /// Lo agregó el proyecto y se puede quitar.
  final bool removable;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowRequirement &&
          name == other.name &&
          required == other.required &&
          missing == other.missing &&
          removable == other.removable;

  @override
  int get hashCode => Object.hash(name, required, missing, removable);
}

/// Todo lo que el panel del flujo muestra, ya calculado.
class FlowProgress {
  const FlowProgress({
    required this.steps,
    required this.phase,
    required this.costUsd,
    required this.audits,
    required this.recoveries,
    required this.skills,
    required this.knowledge,
    required this.rules,
    required this.credentialProviders,
    required this.preflightError,
  });

  final List<FlowStep> steps;
  final FlowPhase phase;
  final double costUsd;
  final int audits;
  final int recoveries;
  final List<FlowRequirement> skills;
  final List<FlowRequirement> knowledge;
  final List<FlowRequirement> rules;
  final List<AgentProvider> credentialProviders;

  /// Por qué el preflight no deja correr el caso; vacío si deja.
  final String preflightError;

  /// Los pasos que cuentan para «N de M»: los opcionales sin activar y los
  /// no requeridos no son trabajo pendiente.
  List<FlowStepState> get countedStates => [
    for (final step in steps)
      if (step.state != FlowStepState.available &&
          step.state != FlowStepState.notRequired)
        step.state,
  ];

  int get doneCount =>
      countedStates.where((state) => state == FlowStepState.done).length;

  int get totalCount => countedStates.length;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlowProgress &&
          CollectionEquality.list(steps, other.steps) &&
          phase == other.phase &&
          costUsd == other.costUsd &&
          audits == other.audits &&
          recoveries == other.recoveries &&
          CollectionEquality.list(skills, other.skills) &&
          CollectionEquality.list(knowledge, other.knowledge) &&
          CollectionEquality.list(rules, other.rules) &&
          CollectionEquality.list(
            credentialProviders,
            other.credentialProviders,
          ) &&
          preflightError == other.preflightError;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(steps),
    phase,
    costUsd,
    audits,
    recoveries,
    Object.hashAll(skills),
    Object.hashAll(knowledge),
    Object.hashAll(rules),
    Object.hashAll(credentialProviders),
    preflightError,
  );
}
