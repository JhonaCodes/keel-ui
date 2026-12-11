import 'package:keel_core/integrations/git_worktree/git_worktree.dart';
import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_blocker.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_chip.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_factor.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_item.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_kpi.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_touch.dart';

/// Cómo terminó la sesión: lista para revisar (salió el PR o la revisión
/// cerró en GO) o frenada (NO-GO, caso bloqueado, sesión fallida).
enum SessionClosingTone { ready, blocked }

/// La tarjeta final de una sesión que terminó: la confianza y cómo se
/// calculó, qué se hizo y qué no (y por qué), qué la frenó si terminó mal,
/// los tests, dónde tocó y lo que se tuvo en cuenta.
///
/// Todo sale de lo que la sesión dejó escrito: los cierres `keel-outcome`,
/// los veredictos, las corridas de tests, los bloques de verificación,
/// cobertura y contrafactuales, los archivos cambiados y las llamadas. Lo que
/// no está, no se muestra.
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class SessionClosingSummary {
  const SessionClosingSummary({
    required this.tone,
    required this.title,
    this.isNoGo = false,
    this.projectName = '',
    this.workflowName = '',
    this.agentCount = 0,
    this.durationMs = 0,
    this.pullRequest,
    this.stoppedAt = '',
    this.retryNodeId,
    this.confidence,
    this.factors = const [],
    this.done = const [],
    this.notDone = const [],
    this.blockers = const [],
    this.kpis = const [],
    this.testedBehaviours = const [],
    this.impact = const ImpactGraph(),
    this.touch = const ClosingTouch(),
    this.agents = const [],
    this.skills = const [],
    this.rules = const [],
    this.documents = const [],
    this.tools = const [],
    this.isMerged = false,
    this.cleanup = const [],
  });

  final SessionClosingTone tone;

  /// El ticket de la sesión («CON-2798») o, sin ticket, su título.
  final String title;

  /// Terminó porque la revisión dio NO-GO (y no por un caso bloqueado).
  final bool isNoGo;
  final String projectName;
  final String workflowName;
  final int agentCount;
  final int durationMs;
  final ({int number, String url})? pullRequest;

  /// El paso donde se frenó, en rojo. Vacío si no se sabe.
  final String stoppedAt;

  /// El nodo que «Volver a implementar» reintenta. Null: no hay botón.
  final String? retryNodeId;

  /// De 0 a 100. Null si no hay ningún factor que la mida.
  final int? confidence;
  final List<ClosingFactor> factors;
  final List<ClosingItem> done;
  final List<ClosingItem> notDone;
  final List<ClosingBlocker> blockers;
  final List<ClosingKpi> kpis;

  /// Los nombres de lo que prueban los tests.
  final List<String> testedBehaviours;
  final ImpactGraph impact;
  final ClosingTouch touch;
  final List<ClosingChip> agents;
  final List<ClosingChip> skills;
  final List<ClosingChip> rules;
  final List<ClosingChip> documents;
  final List<ClosingChip> tools;

  /// El PR de la sesión ya entró: lo dice el vigilante de PR, no la sesión.
  final bool isMerged;

  /// Lo que hizo la limpieza del worktree al mergearse el PR, paso por paso.
  final List<MergedCleanupStep> cleanup;

  bool get isReady => tone == SessionClosingTone.ready;

  /// Hay una arista roja en el grafo: por ahí llega la falla.
  bool get hasFailingPath => impact.edges.any((edge) => edge.failing);

  SessionClosingSummary copyWith({
    SessionClosingTone? tone,
    String? title,
    bool? isNoGo,
    String? projectName,
    String? workflowName,
    int? agentCount,
    int? durationMs,
    ({int number, String url})? pullRequest,
    String? stoppedAt,
    String? retryNodeId,
    int? confidence,
    List<ClosingFactor>? factors,
    List<ClosingItem>? done,
    List<ClosingItem>? notDone,
    List<ClosingBlocker>? blockers,
    List<ClosingKpi>? kpis,
    List<String>? testedBehaviours,
    ImpactGraph? impact,
    ClosingTouch? touch,
    List<ClosingChip>? agents,
    List<ClosingChip>? skills,
    List<ClosingChip>? rules,
    List<ClosingChip>? documents,
    List<ClosingChip>? tools,
    bool? isMerged,
    List<MergedCleanupStep>? cleanup,
  }) => SessionClosingSummary(
    tone: tone ?? this.tone,
    title: title ?? this.title,
    isNoGo: isNoGo ?? this.isNoGo,
    projectName: projectName ?? this.projectName,
    workflowName: workflowName ?? this.workflowName,
    agentCount: agentCount ?? this.agentCount,
    durationMs: durationMs ?? this.durationMs,
    pullRequest: pullRequest ?? this.pullRequest,
    stoppedAt: stoppedAt ?? this.stoppedAt,
    retryNodeId: retryNodeId ?? this.retryNodeId,
    confidence: confidence ?? this.confidence,
    factors: factors ?? this.factors,
    done: done ?? this.done,
    notDone: notDone ?? this.notDone,
    blockers: blockers ?? this.blockers,
    kpis: kpis ?? this.kpis,
    testedBehaviours: testedBehaviours ?? this.testedBehaviours,
    impact: impact ?? this.impact,
    touch: touch ?? this.touch,
    agents: agents ?? this.agents,
    skills: skills ?? this.skills,
    rules: rules ?? this.rules,
    documents: documents ?? this.documents,
    tools: tools ?? this.tools,
    isMerged: isMerged ?? this.isMerged,
    cleanup: cleanup ?? this.cleanup,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionClosingSummary &&
          tone == other.tone &&
          title == other.title &&
          isNoGo == other.isNoGo &&
          projectName == other.projectName &&
          workflowName == other.workflowName &&
          agentCount == other.agentCount &&
          durationMs == other.durationMs &&
          pullRequest == other.pullRequest &&
          stoppedAt == other.stoppedAt &&
          retryNodeId == other.retryNodeId &&
          confidence == other.confidence &&
          CollectionEquality.list(factors, other.factors) &&
          CollectionEquality.list(done, other.done) &&
          CollectionEquality.list(notDone, other.notDone) &&
          CollectionEquality.list(blockers, other.blockers) &&
          CollectionEquality.list(kpis, other.kpis) &&
          CollectionEquality.list(testedBehaviours, other.testedBehaviours) &&
          impact == other.impact &&
          touch == other.touch &&
          CollectionEquality.list(agents, other.agents) &&
          CollectionEquality.list(skills, other.skills) &&
          CollectionEquality.list(rules, other.rules) &&
          CollectionEquality.list(documents, other.documents) &&
          CollectionEquality.list(tools, other.tools) &&
          isMerged == other.isMerged &&
          CollectionEquality.list(cleanup, other.cleanup);

  @override
  int get hashCode => Object.hashAll([
    tone,
    title,
    isNoGo,
    projectName,
    workflowName,
    agentCount,
    durationMs,
    pullRequest,
    stoppedAt,
    retryNodeId,
    confidence,
    Object.hashAll(factors),
    Object.hashAll(done),
    Object.hashAll(notDone),
    Object.hashAll(blockers),
    Object.hashAll(kpis),
    Object.hashAll(testedBehaviours),
    impact,
    touch,
    Object.hashAll(agents),
    Object.hashAll(skills),
    Object.hashAll(rules),
    Object.hashAll(documents),
    Object.hashAll(tools),
    isMerged,
    Object.hashAll(cleanup),
  ]);
}
