import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_view.dart';

/// Las tareas de un mismo ticket, juntas bajo «▾ CON-2798 · allowEnquiries
/// 2/4».
///
/// Transitorio: lo arma `SessionPlanViewModel` y no se serializa.
class PlanTicketGroup {
  const PlanTicketGroup({
    required this.ticketKey,
    required this.tasks,
    required this.done,
    required this.total,
    required this.isCollapsed,
    this.topic = '',
  });

  final String ticketKey;

  /// De qué trata, del texto de su primera tarea; vacío si no dice.
  final String topic;
  final List<PlanTaskView> tasks;
  final int done;

  /// Sin las descartadas: no se hacen, así que no cuentan.
  final int total;
  final bool isCollapsed;

  /// Qué parte está hecha, de 0 a 1.
  double get doneRatio => total == 0 ? 0 : (done / total).clamp(0, 1);

  PlanTicketGroup copyWith({
    String? ticketKey,
    String? topic,
    List<PlanTaskView>? tasks,
    int? done,
    int? total,
    bool? isCollapsed,
  }) => PlanTicketGroup(
    ticketKey: ticketKey ?? this.ticketKey,
    topic: topic ?? this.topic,
    tasks: tasks ?? this.tasks,
    done: done ?? this.done,
    total: total ?? this.total,
    isCollapsed: isCollapsed ?? this.isCollapsed,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanTicketGroup &&
          ticketKey == other.ticketKey &&
          topic == other.topic &&
          CollectionEquality.list(tasks, other.tasks) &&
          done == other.done &&
          total == other.total &&
          isCollapsed == other.isCollapsed;

  @override
  int get hashCode => Object.hash(
    ticketKey,
    topic,
    Object.hashAll(tasks),
    done,
    total,
    isCollapsed,
  );
}
