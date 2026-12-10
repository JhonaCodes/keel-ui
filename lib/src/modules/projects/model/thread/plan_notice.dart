import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/plan/plan_task_status.dart';

/// A piece of a plan point's text: plain, or a code name drawn as a chip.
class PlanNoticeSegment {
  const PlanNoticeSegment({required this.text, this.isCode = false});

  final String text;
  final bool isCode;

  PlanNoticeSegment copyWith({String? text, bool? isCode}) =>
      PlanNoticeSegment(text: text ?? this.text, isCode: isCode ?? this.isCode);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanNoticeSegment &&
          text == other.text &&
          isCode == other.isCode;

  @override
  int get hashCode => Object.hash(text, isCode);
}

/// One line of the plan card: «1 ✓ **Decidir el mensaje** en el ViewModel
/// · IM implementador».
class PlanNoticePoint {
  const PlanNoticePoint({
    required this.number,
    required this.status,
    required this.lead,
    this.rest = const [],
    this.owner,
    this.ownerRole = '',
  });

  final int number;
  final PlanTaskStatus status;

  /// The verb, in bold.
  final String lead;

  /// What follows the verb, light, with code names as chips.
  final List<PlanNoticeSegment> rest;

  /// The member in the point's role; null if nobody holds it.
  final ThreadAgentBadge? owner;

  /// The role the planner wrote; shown alone when no member holds it.
  final String ownerRole;

  PlanNoticePoint copyWith({
    int? number,
    PlanTaskStatus? status,
    String? lead,
    List<PlanNoticeSegment>? rest,
    ThreadAgentBadge? owner,
    String? ownerRole,
  }) => PlanNoticePoint(
    number: number ?? this.number,
    status: status ?? this.status,
    lead: lead ?? this.lead,
    rest: rest ?? this.rest,
    owner: owner ?? this.owner,
    ownerRole: ownerRole ?? this.ownerRole,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanNoticePoint &&
          number == other.number &&
          status == other.status &&
          lead == other.lead &&
          CollectionEquality.list(rest, other.rest) &&
          owner == other.owner &&
          ownerRole == other.ownerRole;

  @override
  int get hashCode =>
      Object.hash(number, status, lead, Object.hashAll(rest), owner, ownerRole);
}

/// A plan notice of the thread («PLAN DE TRABAJO · 6 puntos», «PLAN · 4 de
/// 6») read as a card: progress, and one line per point.
///
/// Transient: the thread ViewModel builds it from the notice and the
/// session's plan; it is never stored.
class PlanNotice {
  const PlanNotice({
    required this.done,
    required this.total,
    required this.points,
    this.running = 0,
    this.subject = '',
    this.trailing = '',
  });

  final int done;
  final int running;
  final int total;
  final List<PlanNoticePoint> points;

  /// «CON-2799 · toast de enquiry», or empty.
  final String subject;

  /// What the notice brings after the points (the plan's diagram), in
  /// markdown; empty if nothing.
  final String trailing;

  double get doneRatio => total == 0 ? 0 : (done / total).clamp(0, 1);

  double get runningRatio =>
      total == 0 ? 0 : (running / total).clamp(0, 1 - doneRatio);

  PlanNotice copyWith({
    int? done,
    int? running,
    int? total,
    List<PlanNoticePoint>? points,
    String? subject,
    String? trailing,
  }) => PlanNotice(
    done: done ?? this.done,
    running: running ?? this.running,
    total: total ?? this.total,
    points: points ?? this.points,
    subject: subject ?? this.subject,
    trailing: trailing ?? this.trailing,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanNotice &&
          done == other.done &&
          running == other.running &&
          total == other.total &&
          CollectionEquality.list(points, other.points) &&
          subject == other.subject &&
          trailing == other.trailing;

  @override
  int get hashCode => Object.hash(
    done,
    running,
    total,
    Object.hashAll(points),
    subject,
    trailing,
  );
}

/// «@agente necesita tu respuesta: …» read as the agent's question card.
///
/// Transient, like [PlanNotice].
class AgentQuestionNotice {
  const AgentQuestionNotice({
    required this.askerName,
    required this.body,
    required this.askedAt,
    this.asker,
    this.isWaiting = false,
  });

  /// The member who asks; null if the handle matches nobody.
  final ThreadAgentBadge? asker;
  final String askerName;
  final String body;
  final DateTime askedAt;

  /// The question is still unanswered: the step waits for it.
  final bool isWaiting;

  AgentQuestionNotice copyWith({
    ThreadAgentBadge? asker,
    String? askerName,
    String? body,
    DateTime? askedAt,
    bool? isWaiting,
  }) => AgentQuestionNotice(
    asker: asker ?? this.asker,
    askerName: askerName ?? this.askerName,
    body: body ?? this.body,
    askedAt: askedAt ?? this.askedAt,
    isWaiting: isWaiting ?? this.isWaiting,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AgentQuestionNotice &&
          asker == other.asker &&
          askerName == other.askerName &&
          body == other.body &&
          askedAt == other.askedAt &&
          isWaiting == other.isWaiting;

  @override
  int get hashCode => Object.hash(asker, askerName, body, askedAt, isWaiting);
}
