import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/projects/model/session_subagent.dart';
import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step_item.dart';

/// Cómo está un paso de la línea de tiempo.
enum ThreadStepStatus { done, running, pending, failed }

/// Un paso del hilo como línea de tiempo: quién lo hizo, cuánto tardó, qué
/// escribió y qué herramientas usó en orden, sus subagentes, los archivos
/// que cambió, dónde impacta y su veredicto.
///
/// Un nodo que corre dos veces (implementar → auditar → implementar) da dos
/// pasos: el hilo es cronológico. [workNodeId] vacío es la conversación
/// fuera de un paso (el pedido del usuario, por ejemplo).
///
/// Transitorio: lo arma `SessionThreadViewModel.timelineOf` y no se
/// serializa.
class ThreadStep {
  const ThreadStep({
    required this.workNodeId,
    required this.title,
    required this.status,
    this.owner,
    this.startedAt,
    this.durationMs = 0,
    this.items = const [],
    this.toolRows = const [],
    this.toolTotals = const [],
    this.subagents = const [],
    this.fileChanges = const [],
    this.impactGraph = const ImpactGraph(),
    this.verdict,
    this.notices = const [],
    this.messages = const [],
  });

  final String workNodeId;

  /// El título del nodo (el de su capacidad), o el id si no tiene.
  final String title;
  final ThreadStepStatus status;

  /// El dueño del paso: quien escribió su primer mensaje de agente, o el
  /// dueño del nodo si todavía no habló.
  final ThreadAgentBadge? owner;

  /// Null en un paso pendiente.
  final DateTime? startedAt;

  /// Del primer mensaje al cierre del último turno del paso. En un paso que
  /// corre, hasta ahora.
  final int durationMs;

  /// Texto y herramientas intercalados, en orden.
  final List<ThreadStepItem> items;
  final List<ThreadToolRow> toolRows;

  /// Por categoría, de más a menos usadas.
  final List<ThreadToolTotal> toolTotals;
  final List<SessionSubagent> subagents;

  /// Uno por archivo: el primer «antes» y el último «después» del paso.
  final List<ThreadFileChange> fileChanges;
  final ImpactGraph impactGraph;

  /// El GO / NO-GO del bloque `keel-outcome` del paso. Null si el paso no
  /// dio veredicto.
  final StepVerdict? verdict;

  /// Los avisos de Keel del paso (rol sistema), aparte del texto.
  final List<ChatMessage> notices;

  /// Los mensajes del paso, en orden, tal como se guardaron: los que el hilo
  /// dibuja uno por uno (con su autor, sus acciones y su reintento).
  final List<ChatMessage> messages;

  bool get touchesCode => fileChanges.isNotEmpty;

  /// Un paso fuera de un nodo: la conversación suelta, sin riel ni título.
  bool get isFree => workNodeId.isEmpty;

  /// Lo identifica dentro de la sesión: el mismo nodo puede correr dos veces.
  String get key =>
      '$workNodeId@${startedAt?.microsecondsSinceEpoch ?? status.name}';

  ThreadStep copyWith({
    String? workNodeId,
    String? title,
    ThreadStepStatus? status,
    ThreadAgentBadge? owner,
    DateTime? startedAt,
    int? durationMs,
    List<ThreadStepItem>? items,
    List<ThreadToolRow>? toolRows,
    List<ThreadToolTotal>? toolTotals,
    List<SessionSubagent>? subagents,
    List<ThreadFileChange>? fileChanges,
    ImpactGraph? impactGraph,
    StepVerdict? verdict,
    List<ChatMessage>? notices,
    List<ChatMessage>? messages,
  }) => ThreadStep(
    workNodeId: workNodeId ?? this.workNodeId,
    title: title ?? this.title,
    status: status ?? this.status,
    owner: owner ?? this.owner,
    startedAt: startedAt ?? this.startedAt,
    durationMs: durationMs ?? this.durationMs,
    items: items ?? this.items,
    toolRows: toolRows ?? this.toolRows,
    toolTotals: toolTotals ?? this.toolTotals,
    subagents: subagents ?? this.subagents,
    fileChanges: fileChanges ?? this.fileChanges,
    impactGraph: impactGraph ?? this.impactGraph,
    verdict: verdict ?? this.verdict,
    notices: notices ?? this.notices,
    messages: messages ?? this.messages,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadStep &&
          workNodeId == other.workNodeId &&
          title == other.title &&
          status == other.status &&
          owner == other.owner &&
          startedAt == other.startedAt &&
          durationMs == other.durationMs &&
          CollectionEquality.list(items, other.items) &&
          CollectionEquality.list(toolRows, other.toolRows) &&
          CollectionEquality.list(toolTotals, other.toolTotals) &&
          CollectionEquality.list(subagents, other.subagents) &&
          CollectionEquality.list(fileChanges, other.fileChanges) &&
          impactGraph == other.impactGraph &&
          verdict == other.verdict &&
          CollectionEquality.list(notices, other.notices) &&
          CollectionEquality.list(messages, other.messages);

  @override
  int get hashCode => Object.hash(
    workNodeId,
    title,
    status,
    owner,
    startedAt,
    durationMs,
    Object.hashAll(items),
    Object.hashAll(toolRows),
    Object.hashAll(toolTotals),
    Object.hashAll(subagents),
    Object.hashAll(fileChanges),
    impactGraph,
    verdict,
    Object.hashAll(notices),
    Object.hashAll(messages),
  );
}
