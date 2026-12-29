import 'dart:async';
import 'dart:convert';
import 'discovery.dart';
import 'simulation.dart';

typedef LogicIntent = ({
  String workspaceId,
  String projectId,
  String root,
  String action,
  String id,
  Map<String, dynamic> inputs,
});
final _intents = StreamController<LogicIntent>.broadcast();
Stream<LogicIntent> get logicIntents => _intents.stream;

Future<String> queryLogic({
  required String workspaceId,
  required String projectId,
  required String root,
  required String action,
  required String focus,
  Map<String, dynamic> inputs = const {},
}) async {
  if (!{
    'focus',
    'isolate',
    'explain',
    'simulate',
    'compare',
  }.contains(action)) {
    throw ArgumentError('Unknown logic action');
  }
  final history = await LogicDiscovery(
    workspaceId: workspaceId,
    projectId: projectId,
    root: root,
  ).load();
  final g = history.latest;
  final terms = focus.trim().toLowerCase();
  final matches = g.nodes.where(
    (n) =>
        n.title.toLowerCase().contains(terms) ||
        n.id.toLowerCase().contains(terms),
  );
  final node = g.node(focus) ?? (matches.length == 1 ? matches.first : null);
  if (node == null && action != 'compare') {
    return jsonEncode({
      'choose': matches.take(12).map((n) => [n.id, n.title]).toList(),
      'total': matches.length,
    });
  }
  final id = node?.id ?? '';
  _intents.add((
    workspaceId: workspaceId,
    projectId: projectId,
    root: root,
    action: action,
    id: id,
    inputs: inputs,
  ));
  final last = history.versions.length - 1;
  final diff = action == 'compare' && last > 0
      ? history.compare(last - 1, last)
      : null;
  final run = action == 'simulate'
      ? LogicRun.simulate(g, inputs, start: id)
      : null;
  return jsonEncode({
    'revision': g.revision,
    'partial': g.partial,
    if (node != null) ...{
      'node': node.toJson(),
      'links': g.edges
          .where((e) => e.from == id || e.to == id)
          .take(16)
          .map((e) => e.toJson())
          .toList(),
    },
    if (run != null) ...{
      'simulation': run.frames.take(30).toList(),
      'decisions': run.decisions,
      'warning': run.warning,
      'steps': run.frames.length,
    },
    if (action == 'compare')
      'changes': diff == null
          ? 'No earlier version'
          : {
              'added': diff.added.take(20).toList(),
              'removed': diff.removed.take(20).toList(),
              'modified': diff.modified.take(20).toList(),
              'newRoutes': diff.addedEdges.length,
              'removedRoutes': diff.removedEdges.length,
            },
  });
}
