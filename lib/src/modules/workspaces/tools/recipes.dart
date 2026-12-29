part of 'workspace_tools.dart';

// Only these typed, pure operations can be materialized. Never deserialize
// executable logic or promote sample data, paths, or team-specific metadata.
const _previousSummary = WorkspaceTool(
  'tests.summary',
  'Summarize Flutter test output',
  origin: 'generated',
  parameters: {'output': 'text'},
  tags: 'pruebas fallos resumen tests',
  effect: 'Parse supplied text in memory',
  output: 'passed, failed, skipped',
);

const _templates = {
  'tests.summary': WorkspaceTool(
    'tests.summary',
    'Summarize Flutter or Rust test output',
    version: '2',
    origin: 'generated',
    parameters: {'output': 'text'},
    tags: 'pruebas fallos resumen tests',
    effect: 'Parse supplied text in memory',
    output: 'passed, failed, skipped',
  ),
  'lines.unique': WorkspaceTool(
    'lines.unique',
    'Count distinct nonempty lines',
    origin: 'generated',
    parameters: {'text': 'text'},
    tags: 'duplicados líneas repetidos',
    effect: 'Count supplied text in memory',
    output: 'total, unique',
  ),
};

Object _interpret(WorkspaceTool tool, Map<String, dynamic> args) {
  final id = tool.id;
  if (id == 'lines.unique') {
    final lines = const LineSplitter()
        .convert(args['text'])
        .where((line) => line.trim().isNotEmpty);
    return {'total': lines.length, 'unique': lines.toSet().length};
  }
  if (id != 'tests.summary') throw const _Rejected('Unknown recipe');
  final output = args['output'] as String;
  final rust = RegExp(
    r'test result: (?:ok|FAILED)\. (\d+) passed; (\d+) failed; (\d+) ignored',
  ).allMatches(output).toList();
  if (tool.version == '2' && rust.isNotEmpty) {
    int count(int group) =>
        rust.fold(0, (sum, m) => sum + int.parse(m[group]!));
    return {'passed': count(1), 'failed': count(2), 'skipped': count(3)};
  }
  final flutter = RegExp(
    r'\+(\d+)(?: ~(\d+))?(?: -(\d+))?: (?:All tests passed|Some tests failed|All tests skipped)',
  ).allMatches(output);
  if (flutter.isEmpty) throw const _Rejected('No complete test result found');
  final last = flutter.last;
  return {
    'passed': int.parse(last[1]!),
    'failed': int.parse(last[3] ?? '0'),
    'skipped': int.parse(last[2] ?? '0'),
  };
}

String _recipeKey(WorkspaceTool tool) =>
    'workspace_recipe_${tool.id}_v${tool.version}';

Future<void> _publish(WorkspaceTool tool, KeelStore? store) =>
    _serialize(() async {
      final (input, expected) = switch (tool.id) {
        'tests.summary' => (
          {'output': '+3 ~1 -2: Some tests failed.'},
          {'passed': 3, 'failed': 2, 'skipped': 1},
        ),
        'lines.unique' => ({'text': 'a\nb\na'}, {'total': 3, 'unique': 2}),
        _ => throw const _Rejected('Unsupported recipe'),
      };
      tool.validate(input);
      if (jsonEncode(_interpret(tool, input)) != jsonEncode(expected)) {
        throw const _Rejected('Invalid recipe');
      }
      final key = _recipeKey(tool);
      final prior = await store?.get(key);
      if (prior != null && !_matches(prior, tool)) {
        throw const _Rejected('Version mismatch');
      }
      if (prior == null) await store?.put(key, tool.toJson());
      await store?.put('workspace_recipe_active_${tool.id}', {
        'version': tool.version,
      });
    });

bool _matches(Map<String, dynamic> stored, WorkspaceTool tool) {
  final expected = tool.toJson();
  return expected.length == stored.length &&
      expected.entries.every(
        (e) => jsonEncode(stored[e.key]) == jsonEncode(e.value),
      );
}

Future<List<WorkspaceTool>> _recipes(KeelStore? store) async {
  final result = <WorkspaceTool>[];
  for (final current in _templates.values) {
    final active = await store?.get('workspace_recipe_active_${current.id}');
    final tool =
        current.id == _previousSummary.id &&
            active?['version'] == _previousSummary.version
        ? _previousSummary
        : current;
    final persisted = await store?.get(_recipeKey(tool));
    if (persisted != null && _matches(persisted, tool)) {
      result.add(tool);
    } else if (tool.id == _previousSummary.id && tool != _previousSummary) {
      final previous = await store?.get(_recipeKey(_previousSummary));
      if (previous != null && _matches(previous, _previousSummary)) {
        result.add(_previousSummary);
      }
    }
  }
  return result;
}
