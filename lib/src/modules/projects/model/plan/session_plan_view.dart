import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_view.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_ticket_group.dart';

/// El plan de una sesión listo para dibujar: las tareas sin ticket sueltas
/// arriba, las demás agrupadas por ticket, los totales del encabezado y la
/// cadena de pasos del flujo que muestra el detalle.
///
/// Transitorio: lo arma `SessionPlanViewModel` y no se serializa.
class SessionPlanView {
  const SessionPlanView({
    required this.projectId,
    required this.sessionId,
    this.loose = const [],
    this.groups = const [],
    this.done = 0,
    this.running = 0,
    this.total = 0,
    this.discarded = 0,
    this.chain = const [],
    this.selectedItemId,
    this.workDir = '',
  });

  final String projectId;
  final String sessionId;

  /// Las tareas sin ticket, en el orden del plan.
  final List<PlanTaskView> loose;
  final List<PlanTicketGroup> groups;
  final int done;
  final int running;

  /// Sin las descartadas.
  final int total;
  final int discarded;

  /// Los títulos de los pasos del flujo, en orden: «Planificar → Implementar
  /// → Auditar → Entregar».
  final List<String> chain;

  /// La tarea abierta en el detalle, resaltada en la lista.
  final String? selectedItemId;

  /// Dónde trabaja la sesión: el worktree al que hizo `cd` por última vez,
  /// o el directorio del proyecto.
  final String workDir;

  bool get isEmpty => loose.isEmpty && groups.isEmpty;

  /// Nada por hacer: todo hecho o descartado.
  bool get isComplete => !isEmpty && done >= total;

  double get doneRatio => total == 0 ? 0 : (done / total).clamp(0, 1);

  double get runningRatio =>
      total == 0 ? 0 : (running / total).clamp(0, 1 - doneRatio);

  SessionPlanView copyWith({
    String? projectId,
    String? sessionId,
    List<PlanTaskView>? loose,
    List<PlanTicketGroup>? groups,
    int? done,
    int? running,
    int? total,
    int? discarded,
    List<String>? chain,
    String? selectedItemId,
    String? workDir,
  }) => SessionPlanView(
    projectId: projectId ?? this.projectId,
    sessionId: sessionId ?? this.sessionId,
    loose: loose ?? this.loose,
    groups: groups ?? this.groups,
    done: done ?? this.done,
    running: running ?? this.running,
    total: total ?? this.total,
    discarded: discarded ?? this.discarded,
    chain: chain ?? this.chain,
    selectedItemId: selectedItemId ?? this.selectedItemId,
    workDir: workDir ?? this.workDir,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionPlanView &&
          projectId == other.projectId &&
          sessionId == other.sessionId &&
          CollectionEquality.list(loose, other.loose) &&
          CollectionEquality.list(groups, other.groups) &&
          done == other.done &&
          running == other.running &&
          total == other.total &&
          discarded == other.discarded &&
          CollectionEquality.list(chain, other.chain) &&
          selectedItemId == other.selectedItemId &&
          workDir == other.workDir;

  @override
  int get hashCode => Object.hash(
    projectId,
    sessionId,
    Object.hashAll(loose),
    Object.hashAll(groups),
    done,
    running,
    total,
    discarded,
    Object.hashAll(chain),
    selectedItemId,
    workDir,
  );
}
