import 'graph.dart';
export 'graph.dart';

class LogicDiff {
  const LogicDiff({
    required this.added,
    required this.removed,
    required this.modified,
    required this.addedEdges,
    required this.removedEdges,
  });
  final Set<String> added, removed, modified;
  final List<LogicEdge> addedEdges, removedEdges;

  bool get isEmpty =>
      added.isEmpty &&
      removed.isEmpty &&
      modified.isEmpty &&
      addedEdges.isEmpty &&
      removedEdges.isEmpty;

  factory LogicDiff.between(LogicGraph a, LogicGraph b) {
    if (a.id != b.id) throw ArgumentError('Different project scopes');
    final old = {for (final n in a.nodes) n.id: n};
    final current = {for (final n in b.nodes) n.id: n};
    final starts = {for (final e in a.edges) e.key: e};
    final ends = {for (final e in b.edges) e.key: e};
    return LogicDiff(
      added: current.keys.toSet().difference(old.keys.toSet()),
      removed: old.keys.toSet().difference(current.keys.toSet()),
      modified: {
        for (final n in b.nodes)
          if (old.containsKey(n.id) &&
              (old[n.id]!.kind != n.kind ||
                  old[n.id]!.title != n.title ||
                  old[n.id]!.signature != n.signature ||
                  old[n.id]!.expression != n.expression))
            n.id,
      },
      addedEdges: [
        for (final e in b.edges)
          if (!starts.containsKey(e.key)) e,
      ],
      removedEdges: [
        for (final e in a.edges)
          if (!ends.containsKey(e.key)) e,
      ],
    );
  }
}

class LogicHistory {
  const LogicHistory({required this.versions});
  final List<LogicGraph> versions;
  LogicGraph get latest => versions.last;
  LogicDiff compare(int before, int after) =>
      LogicDiff.between(versions[before], versions[after]);

  factory LogicHistory.example() => LogicHistory(
    versions: [
      for (final threshold in [4000, 5000, 10000]) _purchase(threshold),
    ],
  );
}

LogicGraph _purchase(int threshold) {
  LogicNode node(
    String id,
    String title,
    LogicKind kind,
    String description, [
    String expression = '',
  ]) => LogicNode(
    id: id,
    title: title,
    kind: kind,
    description: description,
    expression: expression,
    module: 'Compras',
    view: 'Solicitud de compra',
    evidence: LogicEvidence.example,
  );
  LogicEdge edge(String from, String to, [String label = '']) => LogicEdge(
    from: from,
    to: to,
    label: label,
    evidence: LogicEvidence.example,
  );
  final limit = threshold == 10000 ? r'$10.000' : '\$${threshold ~/ 1000}.000';
  return LogicGraph(
    id: 'example.purchase',
    title: 'Ejemplo · Aprobación de compras',
    example: true,
    revision: 'demo-$threshold',
    author: 'Ejemplo ficticio',
    date: DateTime.utc(
      2026,
      1,
      const [4000, 5000, 10000].indexOf(threshold) + 1,
    ),
    nodes: [
      node(
        'purchase',
        'Solicitud de compra',
        LogicKind.event,
        'Enviar una compra a aprobación.',
      ),
      node(
        'budget',
        '¿Hay presupuesto?',
        LogicKind.condition,
        'Sin fondos, la solicitud se devuelve.',
        'hasBudget',
      ),
      node(
        'return',
        'Devolver',
        LogicKind.result,
        'La solicitud queda sin aprobar.',
      ),
      node(
        'limit',
        '¿Supera $limit?',
        LogicKind.rule,
        'Por encima de $limit aprueba Gerencia. Hasta ese monto inclusive aprueba el jefe de área.',
        'amount > $threshold',
      ),
      node(
        'management',
        'Gerencia',
        LogicKind.action,
        'Enviar a Gerencia para aprobación.',
      ),
      node(
        'chief',
        'Jefe de área',
        LogicKind.action,
        'Enviar al jefe de área para aprobación.',
      ),
      node(
        'notify',
        'Notificar',
        LogicKind.parallel,
        'Registrar y enviar correo en paralelo.',
      ),
      node(
        'history',
        'Historial',
        LogicKind.persistence,
        'Guardar el resultado.',
      ),
      node(
        'mail',
        'Correo',
        LogicKind.notification,
        'Enviar un correo al solicitante.',
      ),
    ],
    edges: [
      edge('purchase', 'budget'),
      edge('budget', 'limit', 'Sí'),
      edge('budget', 'return', 'No'),
      edge('limit', 'management', 'Sí'),
      edge('limit', 'chief', 'No'),
      edge('management', 'notify'),
      edge('chief', 'notify'),
      edge('notify', 'history'),
      edge('notify', 'mail'),
    ],
  );
}
