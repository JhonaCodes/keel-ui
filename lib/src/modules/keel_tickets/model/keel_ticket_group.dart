import 'package:flutter/foundation.dart';

import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';

/// The tickets of one project, as «Por hacer» lists them.
@immutable
class KeelTicketGroup {
  const KeelTicketGroup({required this.project, required this.tickets});

  /// Empty for the tickets without a project.
  final String project;
  final List<KeelTicket> tickets;

  KeelTicketGroup copyWith({String? project, List<KeelTicket>? tickets}) =>
      KeelTicketGroup(
        project: project ?? this.project,
        tickets: tickets ?? this.tickets,
      );

  factory KeelTicketGroup.fromJson(Map<String, dynamic> json) =>
      KeelTicketGroup(
        project: json['project'] as String? ?? '',
        tickets: switch (json['tickets']) {
          final List<Object?> rows =>
            rows
                .whereType<Map<String, dynamic>>()
                .map(KeelTicket.fromJson)
                .toList(growable: false),
          _ => const <KeelTicket>[],
        },
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'project': project,
    'tickets': tickets.map((ticket) => ticket.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeelTicketGroup &&
          project == other.project &&
          listEquals(tickets, other.tickets);

  @override
  int get hashCode => Object.hash(project, Object.hashAll(tickets));
}
