import 'graph.dart';

/// A closed grammar. No project code or side effects are executed.
final _predicate = RegExp(
  r'^([\w.]+)\s*(>=|<=|==|!=|>|<)\s*(-?\d+(?:\.\d+)?|true|false)$',
);

bool? evaluate(String expression, Map<String, dynamic> inputs) {
  final text = expression.trim();
  if (inputs[text] is bool && RegExp(r'^[\w.]+$').hasMatch(text)) {
    return inputs[text];
  }
  final match = _predicate.firstMatch(text);
  if (match == null) return null;
  final a = inputs[match[1]], b = num.tryParse(match[3]!);
  if (b == null) {
    if (a is! bool) return null;
    return switch (match[2]) {
      '==' => a == (match[3] == 'true'),
      '!=' => a != (match[3] == 'true'),
      _ => null,
    };
  }
  if (a is! num || !a.isFinite) return null;
  return switch (match[2]) {
    '>' => a > b,
    '<' => a < b,
    '>=' => a >= b,
    '<=' => a <= b,
    '==' => a == b,
    '!=' => a != b,
    _ => null,
  };
}

class LogicRun {
  final List<List<String>> frames = [];
  final Map<String, bool> decisions = {};
  final Set<String> errors = {};
  final Set<(String, String, String)> taken = {};
  String warning = '';
  Set<String> through(int step) =>
      frames.take(step + 1).expand((f) => f).toSet();

  LogicRun();

  factory LogicRun.simulate(
    LogicGraph g,
    Map<String, dynamic> inputs, {
    String? start,
  }) {
    final run = LogicRun();
    final incoming = g.edges.map((e) => e.to).toSet();
    final first = g.example
        ? 'purchase'
        : start ??
              g.nodes.where((n) => !incoming.contains(n.id)).firstOrNull?.id;
    if (first == null || g.node(first) == null) {
      run.warning = 'Seleccioná un nodo inicial';
      return run;
    }
    var next = <String>{first};
    final visited = <String>{};
    final uncertain = <String>{};
    final inFlight = <String, Set<String>>{};
    final future = <String, Set<String>>{};
    final skipped = <String>{};
    void stop(String id) {
      if (uncertain.add(id)) skipped.addAll(related(g, id)..remove(id));
    }

    while (next.isNotEmpty && visited.length < 512) {
      run.frames.add(next.toList());
      final current = next;
      next = {};
      for (final id in current) {
        visited.add(id);
        final n = g.node(id)!;
        if (n.kind == LogicKind.error) run.errors.add(id);
        final edges = g.edges.where((e) => e.from == id).toList();
        if ([
          LogicKind.condition,
          LogicKind.validation,
          LogicKind.rule,
        ].contains(n.kind)) {
          final bool? value = evaluate(n.expression, inputs);
          if (value == null) {
            run.warning =
                'Evaluación pendiente · ${n.expression.isEmpty ? n.title : n.expression}';
            stop(id);
            continue;
          }
          run.decisions[id] = value;
          final labels = value ? {'sí', 'si', 'yes', 'true'} : {'no', 'false'};
          edges.removeWhere((e) => !labels.contains(e.label.toLowerCase()));
          if (edges.isEmpty) run.warning = 'Sin rama confirmada · ${n.title}';
        }
        if (edges.length > 1 &&
            n.kind != LogicKind.parallel &&
            !(g.example && id == 'notify')) {
          run.warning = 'Orden de ejecución sin confirmar · ${n.title}';
          stop(id);
          continue;
        }
        for (final e in edges) {
          if (![
                LogicEvidence.code,
                LogicEvidence.example,
                LogicEvidence.observed,
              ].contains(e.evidence) ||
              g.node(e.to) == null) {
            run.warning = 'Relación sin confirmar · ${n.title}';
            stop(id);
            continue;
          }
          if (e.to == id || _reaches(future, e.to, id)) {
            run.warning = 'Ciclo detectado · ${n.title}';
            continue;
          }
          run.taken.add(e.key);
          (future[id] ??= {}).add(e.to);
          (inFlight[e.to] ??= {}).add(id);
          if (!visited.contains(e.to) && !current.contains(e.to)) {
            next.add(e.to);
          }
        }
      }
    }
    if (next.isNotEmpty) run.warning = 'Simulación limitada a 512 nodos';
    // Stage events by dependency rather than path length. A shared
    // destination waits for every live predecessor, including slower lanes.
    run.frames.clear();
    var ready = <String>{first};
    final executed = <String>{};
    while (ready.isNotEmpty && executed.length < 512) {
      run.frames.add(ready.toList());
      executed.addAll(ready);
      final candidates = {for (final n in ready) ...?future[n]};
      ready = {
        for (final n in candidates)
          if (visited.contains(n) &&
              !executed.contains(n) &&
              !skipped.contains(n) &&
              executed.containsAll(inFlight[n]!))
            n,
      };
    }
    run.taken.removeWhere(
      (k) => !executed.contains(k.$1) || !executed.contains(k.$2),
    );
    run.decisions.removeWhere((k, _) => !executed.contains(k));
    return run;
  }
}

bool _reaches(Map<String, Set<String>> edges, String start, String target) {
  final work = [start], seen = <String>{};
  while (work.isNotEmpty) {
    final id = work.removeLast();
    if (id == target) return true;
    if (seen.add(id)) work.addAll(edges[id] ?? const {});
  }
  return false;
}

Set<String> related(
  LogicGraph graph,
  String id, {
  bool reverse = false,
  Set<String> stops = const {},
}) {
  final ids = {id};
  final todo = [id];
  final adjacent = <String, List<String>>{};
  for (final e in graph.edges) {
    (adjacent[reverse ? e.to : e.from] ??= []).add(reverse ? e.from : e.to);
  }
  while (todo.isNotEmpty) {
    final item = todo.removeLast();
    if (stops.contains(item)) continue;
    for (final v in adjacent[item] ?? const <String>[]) {
      if (ids.add(v)) todo.add(v);
    }
  }
  return ids;
}
