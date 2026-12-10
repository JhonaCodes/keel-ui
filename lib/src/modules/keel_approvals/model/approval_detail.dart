/// The `detail` object an approval carries, with the fields the nodes write
/// today: a session's decision (`project`, `session_id`, `session_title`,
/// `decision_id`, `question`, `options`, `agent`) and GPT MCP's requests
/// (`path`, `mode`, `reason` of a folder; `tool`, `target` of a catalog
/// change). A field a node did not send is empty.
class ApprovalDetail {
  const ApprovalDetail({
    this.project = '',
    this.sessionId = '',
    this.sessionTitle = '',
    this.decisionId = '',
    this.question = '',
    this.options = const <String>[],
    this.agent = '',
    this.path = '',
    this.mode = '',
    this.reason = '',
    this.tool = '',
    this.target = '',
  });

  final String project;
  final String sessionId;
  final String sessionTitle;
  final String decisionId;

  /// What the session asks, whole (the title carries its first line only).
  final String question;
  final List<String> options;
  final String agent;

  /// The folder GPT asks for, and with which mode (`read` or `write`).
  final String path;
  final String mode;

  /// Why GPT asks for it.
  final String reason;

  /// The catalog tool GPT wants to run, and what it touches.
  final String tool;
  final String target;

  ApprovalDetail copyWith({
    String? project,
    String? sessionId,
    String? sessionTitle,
    String? decisionId,
    String? question,
    List<String>? options,
    String? agent,
    String? path,
    String? mode,
    String? reason,
    String? tool,
    String? target,
  }) => ApprovalDetail(
    project: project ?? this.project,
    sessionId: sessionId ?? this.sessionId,
    sessionTitle: sessionTitle ?? this.sessionTitle,
    decisionId: decisionId ?? this.decisionId,
    question: question ?? this.question,
    options: options ?? this.options,
    agent: agent ?? this.agent,
    path: path ?? this.path,
    mode: mode ?? this.mode,
    reason: reason ?? this.reason,
    tool: tool ?? this.tool,
    target: target ?? this.target,
  );

  factory ApprovalDetail.fromJson(Map<String, dynamic> json) => ApprovalDetail(
    project: _text(json['project']),
    sessionId: _text(json['session_id']),
    sessionTitle: _text(json['session_title']),
    decisionId: _text(json['decision_id']),
    question: _text(json['question']),
    options: switch (json['options']) {
      final List<Object?> options => options.whereType<String>().toList(
        growable: false,
      ),
      _ => const <String>[],
    },
    agent: _text(json['agent']),
    path: _text(json['path']),
    mode: _text(json['mode']),
    reason: _text(json['reason']),
    tool: _text(json['tool']),
    target: _text(json['target']),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'project': project,
    'session_id': sessionId,
    'session_title': sessionTitle,
    'decision_id': decisionId,
    'question': question,
    'options': options,
    'agent': agent,
    'path': path,
    'mode': mode,
    'reason': reason,
    'tool': tool,
    'target': target,
  }..removeWhere((_, value) => value == '' || value is List && value.isEmpty);

  static String _text(Object? value) => switch (value) {
    final String text => text,
    _ => '',
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApprovalDetail &&
          project == other.project &&
          sessionId == other.sessionId &&
          sessionTitle == other.sessionTitle &&
          decisionId == other.decisionId &&
          question == other.question &&
          _sameOptions(options, other.options) &&
          agent == other.agent &&
          path == other.path &&
          mode == other.mode &&
          reason == other.reason &&
          tool == other.tool &&
          target == other.target;

  static bool _sameOptions(List<String> a, List<String> b) =>
      a.length == b.length &&
      a.indexed.every((entry) => entry.$2 == b[entry.$1]);

  @override
  int get hashCode => Object.hash(
    project,
    sessionId,
    sessionTitle,
    decisionId,
    question,
    Object.hashAll(options),
    agent,
    path,
    mode,
    reason,
    tool,
    target,
  );
}
