import 'package:keel_core/modules/projects/model/thread_entry.dart';
import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_row.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_tools_entry.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_crew_entry.dart';

/// Todo lo que el canal de una sesión dibuja de su hilo: el encabezado
/// («workflow X · paso N de M · duración»), el equipo, las filas de la línea
/// de tiempo y las pestañas Cambios / Herramientas / Uso.
///
/// Transitorio: lo arma `SessionThreadViewModel.timelineViewOf` y no se
/// serializa.
class SessionTimelineView {
  const SessionTimelineView({
    required this.timeline,
    this.rows = const [],
    this.crew = const [],
    this.toolEntries = const [],
    this.filter = const ThreadFilter(),
    this.filterNodes = const [],
    this.workflowName = '',
    this.stepNumber = 0,
    this.stepCount = 0,
    this.durationMs = 0,
  });

  final SessionTimeline timeline;

  /// Del más nuevo al más viejo, como los pide la lista invertida.
  final List<SessionTimelineRow> rows;
  final List<ThreadCrewEntry> crew;

  /// La pestaña «Herramientas», ya agrupada.
  final List<SessionToolsEntry> toolEntries;

  /// Cómo dejó el usuario el filtro del hilo.
  final ThreadFilter filter;

  /// Los pasos por los que se puede acotar el hilo.
  final List<({String id, String title})> filterNodes;

  /// Vacío si la sesión no corre con un workflow.
  final String workflowName;

  /// El paso en curso (o el último), de 1 a [stepCount]. Cero sin caso.
  final int stepNumber;
  final int stepCount;

  /// Del primer mensaje al último, o hasta ahora si corre.
  final int durationMs;

  SessionTimelineView copyWith({
    SessionTimeline? timeline,
    List<SessionTimelineRow>? rows,
    List<ThreadCrewEntry>? crew,
    List<SessionToolsEntry>? toolEntries,
    ThreadFilter? filter,
    List<({String id, String title})>? filterNodes,
    String? workflowName,
    int? stepNumber,
    int? stepCount,
    int? durationMs,
  }) => SessionTimelineView(
    timeline: timeline ?? this.timeline,
    rows: rows ?? this.rows,
    crew: crew ?? this.crew,
    toolEntries: toolEntries ?? this.toolEntries,
    filter: filter ?? this.filter,
    filterNodes: filterNodes ?? this.filterNodes,
    workflowName: workflowName ?? this.workflowName,
    stepNumber: stepNumber ?? this.stepNumber,
    stepCount: stepCount ?? this.stepCount,
    durationMs: durationMs ?? this.durationMs,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionTimelineView &&
          timeline == other.timeline &&
          CollectionEquality.list(rows, other.rows) &&
          CollectionEquality.list(crew, other.crew) &&
          CollectionEquality.list(toolEntries, other.toolEntries) &&
          identical(filter, other.filter) &&
          CollectionEquality.list(filterNodes, other.filterNodes) &&
          workflowName == other.workflowName &&
          stepNumber == other.stepNumber &&
          stepCount == other.stepCount &&
          durationMs == other.durationMs;

  @override
  int get hashCode => Object.hash(
    timeline,
    Object.hashAll(rows),
    Object.hashAll(crew),
    Object.hashAll(toolEntries),
    filter,
    Object.hashAll(filterNodes),
    workflowName,
    stepNumber,
    stepCount,
    durationMs,
  );
}
