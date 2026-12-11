import 'package:flutter/foundation.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket_group.dart';

/// «Por hacer»: the tickets waiting in keel-api, the project shown, and
/// whether this PC can take one now.
///
/// Transient state of the screen, read again from keel-api every time it
/// opens: nothing of it is kept on disk.
@immutable
class KeelTicketsState {
  const KeelTicketsState({
    this.tickets = const <KeelTicket>[],
    this.projects = const <String>[],
    this.project,
    this.isSignedIn = false,
    this.nodeId,
    this.loading = false,
    this.failure,
    this.working = const <String>[],
  });

  /// Newest first, as keel-api lists them; a launched one stays, `queued`,
  /// until the next read.
  final List<KeelTicket> tickets;

  /// Every project the last unfiltered read had, for the filter.
  final List<String> projects;

  /// The project shown; null shows every project.
  final String? project;

  /// keel-api is reachable with the person's session.
  final bool isSignedIn;

  /// This PC's node while it is connected and taking tasks; null otherwise,
  /// and then nothing can be launched from here.
  final String? nodeId;
  final bool loading;

  /// The last call that failed; what is on screen stays.
  final KeelApiFailure? failure;

  /// The tickets whose launch or skip is on its way: their buttons are off.
  final List<String> working;

  bool get canLaunch => nodeId != null;

  /// Read, and nothing waits.
  bool get isEmpty => tickets.isEmpty && !loading;

  bool isWorking(String id) => working.contains(id);

  /// Ticket [id] can be launched from here now.
  bool canLaunchTicket(String id) => canLaunch && !isWorking(id);

  /// [tickets] by project, by project name; the tickets without one last.
  List<KeelTicketGroup> get groups {
    final byProject = <String, List<KeelTicket>>{};
    for (final ticket in tickets) {
      byProject.putIfAbsent(ticket.project, () => []).add(ticket);
    }
    final names = byProject.keys.toList()
      ..sort(
        (a, b) => switch ((a.isEmpty, b.isEmpty)) {
          (true, false) => 1,
          (false, true) => -1,
          _ => a.compareTo(b),
        },
      );
    return names
        .map(
          (name) => KeelTicketGroup(
            project: name,
            tickets: byProject[name] ?? const [],
          ),
        )
        .toList(growable: false);
  }

  KeelTicketsState copyWith({
    List<KeelTicket>? tickets,
    List<String>? projects,
    String? project,
    bool clearProject = false,
    bool? isSignedIn,
    String? nodeId,
    bool clearNodeId = false,
    bool? loading,
    KeelApiFailure? failure,
    bool clearFailure = false,
    List<String>? working,
  }) => KeelTicketsState(
    tickets: tickets ?? this.tickets,
    projects: projects ?? this.projects,
    project: clearProject ? null : (project ?? this.project),
    isSignedIn: isSignedIn ?? this.isSignedIn,
    nodeId: clearNodeId ? null : (nodeId ?? this.nodeId),
    loading: loading ?? this.loading,
    failure: clearFailure ? null : (failure ?? this.failure),
    working: working ?? this.working,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeelTicketsState &&
          listEquals(tickets, other.tickets) &&
          listEquals(projects, other.projects) &&
          project == other.project &&
          isSignedIn == other.isSignedIn &&
          nodeId == other.nodeId &&
          loading == other.loading &&
          failure == other.failure &&
          listEquals(working, other.working);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(tickets),
    Object.hashAll(projects),
    project,
    isSignedIn,
    nodeId,
    loading,
    failure,
    Object.hashAll(working),
  );
}
