import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_session_state.dart';

/// Una fila de sesión del proyecto abierto, ya resuelta por el ViewModel:
/// el ticket separado del resto del título, su estado, el avance del plan y
/// si es la abierta.
///
/// Estado transitorio de dibujo, sin `toJson` / `fromJson`.
class SidebarSessionItem {
  const SidebarSessionItem({
    required this.session,
    required this.state,
    required this.titleRest,
    required this.planDone,
    required this.planTotal,
    required this.planRatio,
    required this.isPlanComplete,
    required this.isOpen,
    required this.showsPlan,
    this.ticketId,
  });

  /// La sesión tal cual: la necesitan el plan desplegado y el cierre.
  final Session session;

  final SidebarSessionState state;

  /// El ticket del título (`CON-2797`), si lo trae.
  final String? ticketId;

  /// El título sin el ticket; el título entero si no trae ticket.
  final String titleRest;

  final int planDone;
  final int planTotal;

  /// Qué parte del plan está cumplida, de 0 a 1.
  final double planRatio;
  final bool isPlanComplete;

  /// Es la sesión que el centro está mostrando.
  final bool isOpen;

  /// Se despliega su plan debajo.
  final bool showsPlan;

  bool get hasPlan => planTotal > 0;

  bool get hasTitleRest => titleRest.isNotEmpty;

  SidebarSessionItem copyWith({
    Session? session,
    SidebarSessionState? state,
    String? ticketId,
    String? titleRest,
    int? planDone,
    int? planTotal,
    double? planRatio,
    bool? isPlanComplete,
    bool? isOpen,
    bool? showsPlan,
  }) => SidebarSessionItem(
    session: session ?? this.session,
    state: state ?? this.state,
    ticketId: ticketId ?? this.ticketId,
    titleRest: titleRest ?? this.titleRest,
    planDone: planDone ?? this.planDone,
    planTotal: planTotal ?? this.planTotal,
    planRatio: planRatio ?? this.planRatio,
    isPlanComplete: isPlanComplete ?? this.isPlanComplete,
    isOpen: isOpen ?? this.isOpen,
    showsPlan: showsPlan ?? this.showsPlan,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidebarSessionItem &&
          session == other.session &&
          state == other.state &&
          ticketId == other.ticketId &&
          titleRest == other.titleRest &&
          planDone == other.planDone &&
          planTotal == other.planTotal &&
          planRatio == other.planRatio &&
          isPlanComplete == other.isPlanComplete &&
          isOpen == other.isOpen &&
          showsPlan == other.showsPlan;

  @override
  int get hashCode => Object.hash(
    session,
    state,
    ticketId,
    titleRest,
    planDone,
    planTotal,
    planRatio,
    isPlanComplete,
    isOpen,
    showsPlan,
  );
}
