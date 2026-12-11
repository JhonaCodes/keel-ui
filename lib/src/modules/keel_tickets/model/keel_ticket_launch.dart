import 'package:flutter/foundation.dart';

/// What the launched task does with the ticket.
enum KeelTicketMode {
  investigate('investigate'),
  implement('implement'),
  reply('reply');

  const KeelTicketMode(this.wireValue);

  final String wireValue;

  static KeelTicketMode fromWire(String? value) => values.firstWhere(
    (mode) => mode.wireValue == value,
    orElse: () => implement,
  );
}

/// The body of `POST /tickets/{id}/queue`. It never carries a `workflow`:
/// Keel AI, on the node, picks it after reading the ticket.
@immutable
class KeelTicketLaunch {
  const KeelTicketLaunch({
    required this.nodeId,
    this.mode = KeelTicketMode.implement,
    this.note,
  });

  /// keel-api takes notes up to this long.
  static const int maxNote = 4000;

  /// The node that takes the task: the one the person chose.
  final String nodeId;
  final KeelTicketMode mode;
  final String? note;

  KeelTicketLaunch copyWith({
    String? nodeId,
    KeelTicketMode? mode,
    String? note,
  }) => KeelTicketLaunch(
    nodeId: nodeId ?? this.nodeId,
    mode: mode ?? this.mode,
    note: note ?? this.note,
  );

  factory KeelTicketLaunch.fromJson(Map<String, dynamic> json) =>
      KeelTicketLaunch(
        nodeId: json['node_id'] as String? ?? '',
        mode: KeelTicketMode.fromWire(json['mode'] as String?),
        note: json['note'] as String?,
      );

  /// A blank note is left out.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'node_id': nodeId,
    'mode': mode.wireValue,
    if (note?.trim() case final text? when text.isNotEmpty) 'note': text,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeelTicketLaunch &&
          nodeId == other.nodeId &&
          mode == other.mode &&
          note == other.note;

  @override
  int get hashCode => Object.hash(nodeId, mode, note);
}
