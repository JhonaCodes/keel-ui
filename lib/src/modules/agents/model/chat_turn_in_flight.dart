/// The turn a 1:1 chat was in the middle of, as it is written on disk.
///
/// It is what the next launch of Keel reads to know that the last answer of
/// the chat was not finished, and which message of the thread it belongs to.
class ChatTurnInFlight {
  const ChatTurnInFlight({
    required this.agentId,
    required this.startedAt,
    this.kept = false,
  });

  final String agentId;

  /// Also the timestamp of the answer it writes in the thread.
  final DateTime startedAt;

  /// Its whole answer is already saved in the thread: it must not be told
  /// again, even if its process was not told so in time.
  final bool kept;

  ChatTurnInFlight copyWith({
    String? agentId,
    DateTime? startedAt,
    bool? kept,
  }) => ChatTurnInFlight(
    agentId: agentId ?? this.agentId,
    startedAt: startedAt ?? this.startedAt,
    kept: kept ?? this.kept,
  );

  factory ChatTurnInFlight.fromJson(Map<String, dynamic> json) =>
      ChatTurnInFlight(
        agentId: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        kept: json['kept'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
    'id': agentId,
    'startedAt': startedAt.toIso8601String(),
    'kept': kept,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatTurnInFlight &&
          agentId == other.agentId &&
          startedAt == other.startedAt &&
          kept == other.kept;

  @override
  int get hashCode => Object.hash(agentId, startedAt, kept);

  @override
  String toString() =>
      'ChatTurnInFlight(agentId: $agentId, startedAt: $startedAt, '
      'kept: $kept)';
}
