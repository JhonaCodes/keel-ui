import 'package:keel_core/modules/projects/model/session_plan_item.dart';
import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_status.dart';

/// Una tarea del plan lista para dibujar: su renglón en la lista y todo lo
/// que muestra su detalle.
///
/// Cuando la tarea corresponde a un paso del flujo, el estado en curso, la
/// duración, el responsable, las herramientas y lo último que dijo salen de
/// ese paso; si no, de lo que el plan marcó.
///
/// Transitorio: lo arma `SessionPlanViewModel` y no se serializa.
class PlanTaskView {
  const PlanTaskView({
    required this.item,
    required this.title,
    required this.status,
    this.version = 0,
    this.ticketKey = '',
    this.ticketUrl = '',
    this.owner,
    this.durationMs = 0,
    this.stepKey = '',
    this.stepNumber = 0,
    this.startedAt,
    this.toolTotals = const [],
    this.lastSaid = '',
    this.lastSaidAt,
  });

  final SessionPlanItem item;

  /// El verbo corto («Planificar»), o el texto en una línea.
  final String title;
  final PlanTaskStatus status;

  /// Cuántas veces corrió su paso: de 2 en adelante se lee «· v2».
  final int version;

  /// `CON-2798`, `repo#12`, o vacío si no trae ticket.
  final String ticketKey;

  /// Dónde se abre el ticket; vacío si no se encontró el enlace.
  final String ticketUrl;

  /// Quién la hace: el que habló en su paso, o el miembro de su puesto.
  final ThreadAgentBadge? owner;
  final int durationMs;

  /// El paso del hilo ([ThreadStep.key]) al que lleva «Ir al paso»; vacío
  /// si la tarea no corresponde a ninguno.
  final String stepKey;

  /// En qué paso del flujo va, de 1 en adelante; 0 si no corresponde.
  final int stepNumber;
  final DateTime? startedAt;

  /// Las herramientas y skills que usó su paso, de más a menos usadas.
  final List<ThreadToolTotal> toolTotals;

  /// Lo último que escribió el agente en su paso, sin bloques de código.
  final String lastSaid;
  final DateTime? lastSaidAt;

  bool get hasTicket => ticketKey.isNotEmpty;

  bool get hasStep => stepKey.isNotEmpty;

  bool get isGithubTicket => ticketUrl.contains('github.com');

  PlanTaskView copyWith({
    SessionPlanItem? item,
    String? title,
    PlanTaskStatus? status,
    int? version,
    String? ticketKey,
    String? ticketUrl,
    ThreadAgentBadge? owner,
    int? durationMs,
    String? stepKey,
    int? stepNumber,
    DateTime? startedAt,
    List<ThreadToolTotal>? toolTotals,
    String? lastSaid,
    DateTime? lastSaidAt,
  }) => PlanTaskView(
    item: item ?? this.item,
    title: title ?? this.title,
    status: status ?? this.status,
    version: version ?? this.version,
    ticketKey: ticketKey ?? this.ticketKey,
    ticketUrl: ticketUrl ?? this.ticketUrl,
    owner: owner ?? this.owner,
    durationMs: durationMs ?? this.durationMs,
    stepKey: stepKey ?? this.stepKey,
    stepNumber: stepNumber ?? this.stepNumber,
    startedAt: startedAt ?? this.startedAt,
    toolTotals: toolTotals ?? this.toolTotals,
    lastSaid: lastSaid ?? this.lastSaid,
    lastSaidAt: lastSaidAt ?? this.lastSaidAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanTaskView &&
          item == other.item &&
          title == other.title &&
          status == other.status &&
          version == other.version &&
          ticketKey == other.ticketKey &&
          ticketUrl == other.ticketUrl &&
          owner == other.owner &&
          durationMs == other.durationMs &&
          stepKey == other.stepKey &&
          stepNumber == other.stepNumber &&
          startedAt == other.startedAt &&
          CollectionEquality.list(toolTotals, other.toolTotals) &&
          lastSaid == other.lastSaid &&
          lastSaidAt == other.lastSaidAt;

  @override
  int get hashCode => Object.hash(
    item,
    title,
    status,
    version,
    ticketKey,
    ticketUrl,
    owner,
    durationMs,
    stepKey,
    stepNumber,
    startedAt,
    Object.hashAll(toolTotals),
    lastSaid,
    lastSaidAt,
  );
}
