part of 'workspace_tools.dart';

// The grammar has no literals or user-selected names. A tool's identity,
// metadata, interpreter and fixtures depend only on the operation sequence.
const _inputs = {'lines', 'words'};
const _operators = {
  ..._inputs,
  'trim',
  'lower',
  'nonempty',
  'distinct',
  'sort',
  'reverse',
  'count',
  'top',
  'frequencies',
  'lengths',
  'join',
};
const _outputs = {'count', 'top', 'frequencies', 'lengths', 'join'};
const _plansKey = 'workspace_text_plans_v1';

WorkspaceTool _plan(List<dynamic> parts) {
  if (parts.length < 2 ||
      parts.length > 10 ||
      !_inputs.contains(parts.first) ||
      !_outputs.contains(parts.last)) {
    throw const _Rejected('Expected input, transformations, result');
  }
  final ops = <String>[parts.first];
  for (final op in parts.skip(1).take(parts.length - 2)) {
    if (!_operators.contains(op) ||
        _inputs.contains(op) ||
        _outputs.contains(op)) {
      throw const _Rejected('Invalid operation sequence');
    }
    if (op == ops.last) {
      if (op == 'reverse') {
        ops.removeLast();
      }
      continue;
    }
    ops.add(op);
  }
  ops.add(parts.last);
  final id = 'pipeline.${ops.join('.')}';
  return WorkspaceTool(
    id,
    ops.join(' → '),
    origin: 'generated',
    parameters: const {'text': 'text'},
    effect: 'Transform text in memory',
    tags: 'text transform aggregate',
    output: ops.last,
  );
}

Object _applyPlan(WorkspaceTool tool, String text) {
  final ops = tool.id.split('.').skip(1).toList();
  var rows = ops.first == 'words'
      ? text.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList()
      : const LineSplitter().convert(text).toList();
  if (rows.length > 32768) throw const _Rejected('Too many rows');
  for (final op in ops.skip(1)) {
    switch (op) {
      case 'trim':
        rows = rows.map((s) => s.trim()).toList();
      case 'lower':
        rows = rows.map((s) => s.toLowerCase()).toList();
      case 'nonempty':
        rows = rows.where((s) => s.isNotEmpty).toList();
      case 'distinct':
        rows = rows.toSet().toList();
      case 'sort':
        rows.sort();
      case 'reverse':
        rows = rows.reversed.toList();
      case 'count':
        return {'count': rows.length};
      case 'join':
        return rows.join('\n');
      case 'lengths':
        return rows.map((s) => s.runes.length).toList();
      case 'top':
      case 'frequencies':
        final histogram = <String, int>{};
        for (final s in rows) {
          histogram.update(s, (v) => v + 1, ifAbsent: () => 1);
        }
        final ordered = histogram.entries.toList()
          ..sort(
            (a, b) => a.value == b.value
                ? a.key.compareTo(b.key)
                : b.value.compareTo(a.value),
          );
        return Map<String, int>.fromEntries(
          op == 'top' ? ordered.take(10) : ordered,
        );
      default:
        throw const _Rejected('Unsupported step');
    }
  }
  throw const _Rejected('Missing result');
}

void _verifyPlan(WorkspaceTool tool) {
  // Validate all steps in isolation before writing anything to the global store.
  final fixture = {'text': 'A\nA'};
  tool.validate(fixture);
  final distinct = tool.id.split('.').contains('distinct');
  final n = distinct ? 1 : 2;
  final token = tool.id.split('.').contains('lower') ? 'a' : 'A';
  final expected = switch (tool.output) {
    'count' => {'count': n},
    'join' => List.filled(n, token).join('\n'),
    'lengths' => List.filled(n, 1),
    'top' || 'frequencies' => {token: n},
    _ => throw const _Rejected('Invalid result'),
  };
  if (jsonEncode(expected) != jsonEncode(_applyPlan(tool, fixture['text']!))) {
    throw const _Rejected('Recipe self-test failed');
  }
}

Future<List<WorkspaceTool>> _compositions(KeelStore? store) async {
  final row = await store?.get(_plansKey);
  if (row == null || row['plans'] is! List) return [];
  final result = <WorkspaceTool>[];
  for (final value in (row['plans'] as List).take(256)) {
    try {
      if (value is! Map || value['id'] is! String) continue;
      final tool = _plan((value['id'] as String).split('.').skip(1).toList());
      if (!_matches(Map<String, dynamic>.from(value), tool)) continue;
      _verifyPlan(tool);
      result.add(tool);
    } on Object {
      continue;
    }
  }
  return result;
}

Future<void> _publishPlan(WorkspaceTool tool, KeelStore? store) =>
    _serialize(() async {
      _verifyPlan(tool);
      if (store == null) throw const _Rejected('Catalog unavailable');
      final saved = await _compositions(store);
      if (saved.any((t) => t.id == tool.id)) return;
      if (saved.length >= 256) throw const _Rejected('Catalog at capacity');
      await store.put(_plansKey, {
        'plans': [
          for (final t in [...saved, tool]) t.toJson(),
        ],
      });
    });

Future<void> _forgetPlan(String id, KeelStore? store) => _serialize(() async {
  final saved = await _compositions(store);
  await store?.put(_plansKey, {
    'plans': [
      for (final t in saved)
        if (t.id != id) t.toJson(),
    ],
  });
});
