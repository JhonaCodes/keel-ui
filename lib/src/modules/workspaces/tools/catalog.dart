part of 'workspace_tools.dart';

class WorkspaceTool {
  const WorkspaceTool(
    this.id,
    this.description, {
    this.origin = 'native',
    this.risk = 'read',
    this.version = '1',
    this.parameters = const {},
    this.tags = '',
    this.effect = 'Read local project metadata',
    this.output = 'JSON summary',
  });
  final String id, description, origin, risk, version, tags, effect, output;
  final Map<String, String> parameters;
  Map<String, String> get brief => {'id': id, 'description': description};
  Map<String, dynamic> toJson() => {
    ...brief,
    'origin': origin,
    'risk': risk,
    'version': version,
    'parameters': Map.of(parameters),
    'effect': effect,
    'permission': risk,
    'output': output,
    'tests': 'test/workspace_tools/workspace_tools_test.dart',
  };

  void validate(Map<String, dynamic> args) {
    if (args.length != parameters.length) {
      throw const _Rejected('Invalid arguments');
    }
    for (final field in parameters.entries) {
      final value = args[field.key];
      final valid = switch (field.value) {
        'steps' =>
          value is List &&
              value.length >= 2 &&
              value.length <= 10 &&
              value.every((e) => e is String && _operators.contains(e)),
        'operation' =>
          value is String && RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(value),
        'pr_number' => value is int && value > 0 && value <= 2147483647,
        'recipe' => value is String && _templates.containsKey(value),
        'text' => value is String && value.isNotEmpty && value.length <= 262144,
        _ => false,
      };
      if (!valid) throw _Rejected('Invalid ${field.key}');
    }
  }

  static Set<String> _words(String value) => value
      .toLowerCase()
      .split(RegExp('[^a-z0-9áéíóúñ]+'))
      .where((w) => w.length > 2)
      .toSet();

  static List<WorkspaceTool> rank(
    Iterable<WorkspaceTool> entries,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty || q.length > 8192) return const [];
    final words = _words(q);
    final matches = <(int, WorkspaceTool)>[];
    for (final entry in entries) {
      final score = q == entry.id
          ? 1000
          : _words(entry.id).intersection(words).length * 4 +
                _words(entry.description).intersection(words).length * 2 +
                _words(entry.tags).intersection(words).length;
      if (score > 0) matches.add((score, entry));
    }
    matches.sort(
      (a, b) =>
          a.$1 == b.$1 ? a.$2.id.compareTo(b.$2.id) : b.$1.compareTo(a.$1),
    );
    return matches.take(3).map((item) => item.$2).toList(growable: false);
  }
}
