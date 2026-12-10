import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/modules/projects/model/thread/plan_notice.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';
import 'package:keel_ui/src/modules/projects/model/thread/timeline_rail.dart';

/// Una fila de la línea de tiempo de una sesión, lista para dibujar. El hilo
/// es una lista virtualizada de estas: un paso largo no se arma entero de
/// golpe, se arma fila por fila a medida que se ve.
///
/// Transitorio: lo arma `SessionThreadViewModel.timelineViewOf` y no se
/// serializa.
sealed class SessionTimelineRow {
  const SessionTimelineRow({required this.key, required this.rail});

  /// Estable entre rearmados: ancla el scroll y la entrada animada.
  final String key;
  final TimelineRail rail;

  /// Si es la cabeza del paso [stepKey] ([ThreadStep.key]).
  bool isHeadOf(String? stepKey) =>
      stepKey != null && key == TimelineStepHeadRow.keyOf(stepKey);
}

/// La cabeza de un paso: punto, título, cuánto tardó, quién lo hizo y,
/// si usó muchas herramientas, el resumen que las pliega.
final class TimelineStepHeadRow extends SessionTimelineRow {
  const TimelineStepHeadRow({
    required super.key,
    required super.rail,
    required this.step,
    this.foldKey = '',
  });

  final ThreadStep step;

  /// Vacío: el paso no pliega sus herramientas.
  final String foldKey;

  /// La clave de la cabeza del paso [stepKey].
  static String keyOf(String stepKey) => 'head:$stepKey';

  TimelineStepHeadRow copyWith({
    String? key,
    TimelineRail? rail,
    ThreadStep? step,
    String? foldKey,
  }) => TimelineStepHeadRow(
    key: key ?? this.key,
    rail: rail ?? this.rail,
    step: step ?? this.step,
    foldKey: foldKey ?? this.foldKey,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineStepHeadRow &&
          key == other.key &&
          rail == other.rail &&
          step == other.step &&
          foldKey == other.foldKey;

  @override
  int get hashCode => Object.hash(key, rail, step, foldKey);
}

/// Un mensaje del paso: su cuerpo ya partido en texto y herramientas, y su
/// autor cuando no es el dueño del paso.
final class TimelineMessageRow extends SessionTimelineRow {
  const TimelineMessageRow({
    required super.key,
    required super.rail,
    required this.message,
    required this.parts,
    this.author,
    this.askedBy,
    this.showByline = false,
    this.nodeTitle,
    this.canRetry = false,
  });

  final ChatMessage message;
  final List<MessageBodyPart> parts;

  /// Null en un mensaje del usuario o de un autor que ya no existe.
  final ThreadAgentBadge? author;

  /// Quién hizo la consulta que este mensaje responde.
  final ThreadAgentBadge? askedBy;

  /// El mensaje lleva «sigla · nombre · hora»: lo escribió alguien que no es
  /// el dueño del paso, o está fuera de un paso.
  final bool showByline;
  final String? nodeTitle;

  /// Un error del motor sobre un nodo, con la sesión parada y el caso
  /// abierto: se puede reintentar el paso desde el hilo.
  final bool canRetry;

  TimelineMessageRow copyWith({
    String? key,
    TimelineRail? rail,
    ChatMessage? message,
    List<MessageBodyPart>? parts,
    ThreadAgentBadge? author,
    ThreadAgentBadge? askedBy,
    bool? showByline,
    String? nodeTitle,
    bool? canRetry,
  }) => TimelineMessageRow(
    key: key ?? this.key,
    rail: rail ?? this.rail,
    message: message ?? this.message,
    parts: parts ?? this.parts,
    author: author ?? this.author,
    askedBy: askedBy ?? this.askedBy,
    showByline: showByline ?? this.showByline,
    nodeTitle: nodeTitle ?? this.nodeTitle,
    canRetry: canRetry ?? this.canRetry,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineMessageRow &&
          key == other.key &&
          rail == other.rail &&
          message == other.message &&
          CollectionEquality.list(parts, other.parts) &&
          author == other.author &&
          askedBy == other.askedBy &&
          showByline == other.showByline &&
          nodeTitle == other.nodeTitle &&
          canRetry == other.canRetry;

  @override
  int get hashCode => Object.hash(
    key,
    rail,
    message,
    Object.hashAll(parts),
    author,
    askedBy,
    showByline,
    nodeTitle,
    canRetry,
  );
}

/// Un subagente, como rama del paso.
final class TimelineSubagentRow extends SessionTimelineRow {
  const TimelineSubagentRow({
    required super.key,
    required super.rail,
    required this.view,
  });

  final ThreadSubagentView view;

  TimelineSubagentRow copyWith({
    String? key,
    TimelineRail? rail,
    ThreadSubagentView? view,
  }) => TimelineSubagentRow(
    key: key ?? this.key,
    rail: rail ?? this.rail,
    view: view ?? this.view,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineSubagentRow &&
          key == other.key &&
          rail == other.rail &&
          view == other.view;

  @override
  int get hashCode => Object.hash(key, rail, view);
}

/// El cierre de un paso que tocó código: «Cambios de este paso» siempre, y
/// «Dónde impacta» si hay grafo.
final class TimelineReportsRow extends SessionTimelineRow {
  const TimelineReportsRow({
    required super.key,
    required super.rail,
    required this.changes,
    required this.impact,
  });

  final List<ThreadFileChange> changes;
  final ImpactGraph impact;

  TimelineReportsRow copyWith({
    String? key,
    TimelineRail? rail,
    List<ThreadFileChange>? changes,
    ImpactGraph? impact,
  }) => TimelineReportsRow(
    key: key ?? this.key,
    rail: rail ?? this.rail,
    changes: changes ?? this.changes,
    impact: impact ?? this.impact,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineReportsRow &&
          key == other.key &&
          rail == other.rail &&
          CollectionEquality.list(changes, other.changes) &&
          impact == other.impact;

  @override
  int get hashCode => Object.hash(key, rail, Object.hashAll(changes), impact);
}

/// El GO / NO-GO del paso como evento, con a dónde se puede ir desde ahí.
final class TimelineVerdictRow extends SessionTimelineRow {
  const TimelineVerdictRow({
    required super.key,
    required super.rail,
    required this.verdict,
    this.outcomeSource = '',
    this.canContinue = false,
    this.nextTitle = '',
  });

  final StepVerdict verdict;

  /// El cuerpo del bloque `keel-outcome` que lo dio, para «Ver evidencia».
  /// Vacío si no se encontró.
  final String outcomeSource;

  /// La sesión está quieta con el caso abierto y este es el último paso
  /// que corrió: «Seguir» retoma el flujo.
  final bool canContinue;

  /// El título del próximo paso pendiente, para el botón; vacío si no hay.
  final String nextTitle;

  TimelineVerdictRow copyWith({
    String? key,
    TimelineRail? rail,
    StepVerdict? verdict,
    String? outcomeSource,
    bool? canContinue,
    String? nextTitle,
  }) => TimelineVerdictRow(
    key: key ?? this.key,
    rail: rail ?? this.rail,
    verdict: verdict ?? this.verdict,
    outcomeSource: outcomeSource ?? this.outcomeSource,
    canContinue: canContinue ?? this.canContinue,
    nextTitle: nextTitle ?? this.nextTitle,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineVerdictRow &&
          key == other.key &&
          rail == other.rail &&
          verdict == other.verdict &&
          outcomeSource == other.outcomeSource &&
          canContinue == other.canContinue &&
          nextTitle == other.nextTitle;

  @override
  int get hashCode =>
      Object.hash(key, rail, verdict, outcomeSource, canContinue, nextTitle);
}

/// Un aviso de Keel (rol sistema): qué pasó y qué hacer. The plan and an
/// agent's question are notices too, but each is drawn as its own card.
final class TimelineNoticeRow extends SessionTimelineRow {
  const TimelineNoticeRow({
    required super.key,
    required super.rail,
    required this.message,
    this.plan,
    this.question,
  });

  final ChatMessage message;

  /// The notice is the session's plan.
  final PlanNotice? plan;

  /// The notice is an agent asking the owner something.
  final AgentQuestionNotice? question;

  TimelineNoticeRow copyWith({
    String? key,
    TimelineRail? rail,
    ChatMessage? message,
    PlanNotice? plan,
    AgentQuestionNotice? question,
  }) => TimelineNoticeRow(
    key: key ?? this.key,
    rail: rail ?? this.rail,
    message: message ?? this.message,
    plan: plan ?? this.plan,
    question: question ?? this.question,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineNoticeRow &&
          key == other.key &&
          rail == other.rail &&
          message == other.message &&
          plan == other.plan &&
          question == other.question;

  @override
  int get hashCode => Object.hash(key, rail, message, plan, question);
}
