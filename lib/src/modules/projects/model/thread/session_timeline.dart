import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';

/// La sesión entera como línea de tiempo: los pasos en orden, el equipo, el
/// uso por agente, las herramientas de toda la sesión y todos los archivos
/// que cambió (la pestaña «Cambios»).
///
/// Transitorio: lo arma `SessionThreadViewModel.timelineOf` y no se
/// serializa.
class SessionTimeline {
  const SessionTimeline({
    this.steps = const [],
    this.crew = const [],
    this.usage = const [],
    this.subagentCount = 0,
    this.toolTotals = const [],
    this.toolCallCount = 0,
    this.fileChanges = const [],
  });

  /// Del más viejo al más nuevo; los pasos pendientes del caso al final.
  final List<ThreadStep> steps;

  /// Los miembros de la sesión, con su sigla y su color.
  final List<ThreadAgentBadge> crew;

  /// Una fila por agente que gastó, y una de subagentes juntos si hubo.
  /// La de subagentes no trae tokens: el CLI se los suma al padre.
  final List<AgentUsageRow> usage;
  final int subagentCount;
  final List<ThreadToolTotal> toolTotals;
  final int toolCallCount;

  /// Uno por archivo en toda la sesión: el primer «antes» y el último
  /// «después».
  final List<ThreadFileChange> fileChanges;

  SessionTimeline copyWith({
    List<ThreadStep>? steps,
    List<ThreadAgentBadge>? crew,
    List<AgentUsageRow>? usage,
    int? subagentCount,
    List<ThreadToolTotal>? toolTotals,
    int? toolCallCount,
    List<ThreadFileChange>? fileChanges,
  }) => SessionTimeline(
    steps: steps ?? this.steps,
    crew: crew ?? this.crew,
    usage: usage ?? this.usage,
    subagentCount: subagentCount ?? this.subagentCount,
    toolTotals: toolTotals ?? this.toolTotals,
    toolCallCount: toolCallCount ?? this.toolCallCount,
    fileChanges: fileChanges ?? this.fileChanges,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionTimeline &&
          CollectionEquality.list(steps, other.steps) &&
          CollectionEquality.list(crew, other.crew) &&
          CollectionEquality.list(usage, other.usage) &&
          subagentCount == other.subagentCount &&
          CollectionEquality.list(toolTotals, other.toolTotals) &&
          toolCallCount == other.toolCallCount &&
          CollectionEquality.list(fileChanges, other.fileChanges);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(steps),
    Object.hashAll(crew),
    Object.hashAll(usage),
    subagentCount,
    Object.hashAll(toolTotals),
    toolCallCount,
    Object.hashAll(fileChanges),
  );
}
