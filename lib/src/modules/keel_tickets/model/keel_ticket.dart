/// A ticket of keel-api's inbox (`/v1/keel-bot/tickets`): work the person
/// keeps for Keel — a Linear or GitHub item, a WhatsApp report, an app
/// ticket — and, once launched, the task working it.
library;

import 'package:flutter/foundation.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';

/// The four statuses keel-api keeps for a ticket.
enum KeelTicketStatus {
  discovered('discovered'),
  queued('queued'),
  done('done'),
  skipped('skipped');

  const KeelTicketStatus(this.wireValue);

  final String wireValue;

  /// An unknown status reads as `discovered`: the ticket stays visible.
  static KeelTicketStatus fromWire(String? value) => values.firstWhere(
    (status) => status.wireValue == value,
    orElse: () => discovered,
  );
}

/// The task working a `queued` ticket, as keel-api summarises it.
@immutable
class KeelTicketTask {
  const KeelTicketTask({
    required this.id,
    required this.status,
    this.nodeId,
    this.step,
  });

  final String id;
  final RemoteTaskStatus status;
  final String? nodeId;

  /// What its node's session is doing now, when the node reports it.
  final String? step;

  KeelTicketTask copyWith({
    String? id,
    RemoteTaskStatus? status,
    String? nodeId,
    String? step,
  }) => KeelTicketTask(
    id: id ?? this.id,
    status: status ?? this.status,
    nodeId: nodeId ?? this.nodeId,
    step: step ?? this.step,
  );

  factory KeelTicketTask.fromJson(Map<String, dynamic> json) => KeelTicketTask(
    id: json['id'] as String? ?? '',
    status: RemoteTaskStatus.fromWire(json['status'] as String?),
    nodeId: KeelJson.decodeText(json['node_id']),
    step: KeelJson.decodeText(json['step']),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'status': status.wireValue,
    'node_id': nodeId,
    'step': step,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeelTicketTask &&
          id == other.id &&
          status == other.status &&
          nodeId == other.nodeId &&
          step == other.step;

  @override
  int get hashCode => Object.hash(id, status, nodeId, step);
}

@immutable
class KeelTicket {
  const KeelTicket({
    required this.id,
    required this.title,
    required this.status,
    this.ticketId = '',
    this.project = '',
    this.source = '',
    this.sourceName = '',
    this.description,
    this.sourceUrl,
    this.updatedAt,
    this.task,
  });

  /// keel-api's own id: the one `/queue` and `/skip` take.
  final String id;
  final String title;
  final KeelTicketStatus status;

  /// The source's reference (`PAY-12`, `#42`).
  final String ticketId;

  /// The registered project it is about; empty when none.
  final String project;

  /// `linear`, `github`, `whatsapp`, `app`, `text` or `custom`.
  final String source;

  /// What the app shows as its origin: `Linear`, `GitHub`, `Keel`…
  final String sourceName;
  final String? description;
  final String? sourceUrl;

  /// When the source last changed it, or when keel-api created it.
  final DateTime? updatedAt;

  /// Its task while it is `queued`.
  final KeelTicketTask? task;

  /// Still waiting: it can be launched or skipped.
  bool get isPending => status == KeelTicketStatus.discovered;

  KeelTicket copyWith({
    String? id,
    String? title,
    KeelTicketStatus? status,
    String? ticketId,
    String? project,
    String? source,
    String? sourceName,
    String? description,
    String? sourceUrl,
    DateTime? updatedAt,
    KeelTicketTask? task,
  }) => KeelTicket(
    id: id ?? this.id,
    title: title ?? this.title,
    status: status ?? this.status,
    ticketId: ticketId ?? this.ticketId,
    project: project ?? this.project,
    source: source ?? this.source,
    sourceName: sourceName ?? this.sourceName,
    description: description ?? this.description,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    updatedAt: updatedAt ?? this.updatedAt,
    task: task ?? this.task,
  );

  /// keel-api's ticket. The description is the first non-blank of
  /// `description`, `description_enriched` and `description_raw`, as the
  /// launched task reads it.
  factory KeelTicket.fromJson(Map<String, dynamic> json) => KeelTicket(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    status: KeelTicketStatus.fromWire(json['status'] as String?),
    ticketId: json['ticket_id'] as String? ?? '',
    project: json['project'] as String? ?? '',
    source: json['source'] as String? ?? '',
    sourceName: json['source_name'] as String? ?? '',
    description:
        KeelJson.decodeText(json['description']) ??
        KeelJson.decodeText(json['description_enriched']) ??
        KeelJson.decodeText(json['description_raw']),
    sourceUrl: KeelJson.decodeText(json['source_url']),
    updatedAt:
        KeelJson.decodeTimestamp(json['external_updated_at']) ??
        KeelJson.decodeTimestamp(json['created_at']),
    task: switch (json['task']) {
      final Map<String, dynamic> task => KeelTicketTask.fromJson(task),
      _ => null,
    },
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'status': status.wireValue,
    'ticket_id': ticketId,
    'project': project,
    'source': source,
    'source_name': sourceName,
    'description': description,
    'source_url': sourceUrl,
    'external_updated_at': updatedAt?.toUtc().toIso8601String(),
    'task': task?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeelTicket &&
          id == other.id &&
          title == other.title &&
          status == other.status &&
          ticketId == other.ticketId &&
          project == other.project &&
          source == other.source &&
          sourceName == other.sourceName &&
          description == other.description &&
          sourceUrl == other.sourceUrl &&
          updatedAt == other.updatedAt &&
          task == other.task;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    status,
    ticketId,
    project,
    source,
    sourceName,
    description,
    sourceUrl,
    updatedAt,
    task,
  );
}
