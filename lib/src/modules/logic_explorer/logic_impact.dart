part of 'discovery.dart';

class LogicImpact {
  const LogicImpact({
    required this.graph,
    required this.diff,
    required this.impacted,
    required this.files,
    required this.views,
    required this.tests,
    required this.equivalent,
    required this.message,
  });
  final LogicGraph graph;
  final LogicDiff diff;
  final Set<String> impacted, files, views, tests;

  /// True means the restricted predicate matches, not that tests passed.
  final bool? equivalent;
  final String message;
}

String? _predicateKey(String value) {
  final match = RegExp(
    r'^([a-zA-Z_]\w*(?:\.\w+)*)\s*(>=|<=|==|!=|>|<)\s*(-?\d+(?:\.\d+)?|true|false)$',
  ).firstMatch(value.trim());
  return match == null ? null : '${match[1]} ${match[2]} ${match[3]}';
}

LogicImpact _impact(
  LogicGraph baseline,
  LogicGraph graph,
  String id,
  bool? equivalent,
  String message,
) {
  final changed = LogicDiff.between(baseline, graph);
  final impacted = <String>{id};
  final files = <String>{}, tests = <String>{}, views = <String>{};
  for (final g in [baseline, graph]) {
    for (final reverse in [false, true]) {
      final links = <String, List<String>>{};
      for (final e in g.edges) {
        (links[reverse ? e.to : e.from] ??= []).add(reverse ? e.from : e.to);
      }
      final todo = [id];
      final visited = <String>{};
      while (todo.isNotEmpty) {
        final current = todo.removeLast();
        if (!visited.add(current)) continue;
        final n = g.node(current);
        if (n == null) continue;
        impacted.add(n.id);
        tests.addAll(n.tests);
        if (n.file.isNotEmpty) files.add(n.file);
        if (n.view.isNotEmpty) views.add(n.view);
        todo.addAll(links[current] ?? const []);
      }
    }
  }
  return LogicImpact(
    graph: graph,
    diff: changed,
    impacted: impacted,
    files: files,
    views: views,
    tests: tests,
    equivalent: equivalent,
    message: message,
  );
}

extension LogicVerification on LogicDiscovery {
  LogicImpact preview(
    LogicGraph graph,
    String nodeId,
    String proposedExpression,
  ) {
    final target = graph.node(nodeId);
    if (target == null || (!graph.example && graph.id != _scope)) {
      throw ArgumentError('Invalid target');
    }
    final predicate = _predicateKey(proposedExpression);
    if (predicate == null || _predicateKey(target.expression) == null) {
      return _impact(
        graph,
        graph,
        nodeId,
        null,
        'Impacto potencial. La solicitud requiere revisión de la regla.',
      );
    }
    final next = LogicGraph.fromJson({
      ...graph.toJson(),
      'revision': 'proposal-${_hash([graph.revision, nodeId, predicate])}',
      'nodes': [
        for (final n in graph.nodes)
          if (n.id == nodeId)
            {...n.toJson(), 'expression': predicate, 'evidence': 'pending'}
          else
            n.toJson(),
      ],
    });
    return _impact(
      graph,
      next,
      nodeId,
      null,
      'Vista previa local. No se modificaron archivos.',
    );
  }

  Future<LogicImpact> verify(
    LogicGraph graph,
    String nodeId,
    String proposedExpression,
  ) async {
    if (graph.example || graph.id != _scope || graph.node(nodeId) == null) {
      throw ArgumentError('Invalid target');
    }
    final current = (await load(refresh: true)).latest;
    final expected = _predicateKey(proposedExpression);
    final n = current.node(nodeId);
    final got = n == null ? null : _predicateKey(n.expression);
    final reliable =
        n != null &&
        n.evidence == LogicEvidence.code &&
        n.file == graph.node(nodeId)?.file &&
        !current.warnings.any((w) => w.contains(n.file));
    final equivalent = expected == null || got == null || !reliable
        ? null
        : got == expected;
    return _impact(graph, current, nodeId, equivalent, switch (equivalent) {
      true =>
        'El predicado coincide. Falta validar el comportamiento con pruebas.',
      false => 'El predicado encontrado difiere de la propuesta.',
      null => 'No hay evidencia suficiente para verificar la equivalencia.',
    });
  }
}
