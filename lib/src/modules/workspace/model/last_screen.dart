import 'package:keel_ui/src/modules/workspace/model/workspace_lens.dart';

/// The screen that was open when Keel closed, as it is written on disk.
///
/// It holds more than what [lens] shows: the sidebar keeps the project open
/// behind a chat, and it comes back like that.
class LastScreen {
  const LastScreen({
    required this.lens,
    this.boardId,
    this.agentId,
    this.projectId,
    this.sessionId,
    this.requirementId,
  });

  final WorkspaceLens lens;
  final String? boardId;
  final String? agentId;
  final String? projectId;
  final String? sessionId;
  final String? requirementId;

  LastScreen copyWith({
    WorkspaceLens? lens,
    String? boardId,
    String? agentId,
    String? projectId,
    String? sessionId,
    String? requirementId,
  }) => LastScreen(
    lens: lens ?? this.lens,
    boardId: boardId ?? this.boardId,
    agentId: agentId ?? this.agentId,
    projectId: projectId ?? this.projectId,
    sessionId: sessionId ?? this.sessionId,
    requirementId: requirementId ?? this.requirementId,
  );

  factory LastScreen.fromJson(Map<String, dynamic> json) => LastScreen(
    lens: WorkspaceLens.values.byName(json['lens'] as String),
    boardId: json['boardId'] as String?,
    agentId: json['agentId'] as String?,
    projectId: json['projectId'] as String?,
    sessionId: json['sessionId'] as String?,
    requirementId: json['requirementId'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'lens': lens.name,
    'boardId': boardId,
    'agentId': agentId,
    'projectId': projectId,
    'sessionId': sessionId,
    'requirementId': requirementId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LastScreen &&
          lens == other.lens &&
          boardId == other.boardId &&
          agentId == other.agentId &&
          projectId == other.projectId &&
          sessionId == other.sessionId &&
          requirementId == other.requirementId;

  @override
  int get hashCode =>
      Object.hash(lens, boardId, agentId, projectId, sessionId, requirementId);

  @override
  String toString() =>
      'LastScreen(lens: $lens, boardId: $boardId, agentId: $agentId, '
      'projectId: $projectId, sessionId: $sessionId, '
      'requirementId: $requirementId)';
}
