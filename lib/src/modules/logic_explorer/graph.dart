/// Source-derived evidence is never upgraded to an observed trace by simulation.
enum LogicEvidence { code, inferred, observed, documented, pending, example }

enum LogicKind {
  event,
  view,
  component,
  action,
  condition,
  validation,
  rule,
  state,
  api,
  persistence,
  asyncEvent,
  notification,
  navigation,
  error,
  subflow,
  result,
  parallel,
}

class LogicNode {
  const LogicNode({
    required this.id,
    required this.title,
    required this.kind,
    this.description = '',
    this.expression = '',
    this.file = '',
    this.module = '',
    this.view = '',
    this.line,
    this.evidence = LogicEvidence.pending,
    this.tests = const [],
    this.signature = '',
    this.symbol = '',
  });

  final String id,
      title,
      description,
      expression,
      file,
      module,
      view,
      signature,
      symbol;
  final int? line;
  final LogicKind kind;
  final LogicEvidence evidence;

  /// Test files mentioning this symbol. A reference isn't a passing test.
  final List<String> tests;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'kind': kind.name,
    'description': description,
    'expression': expression,
    'file': file,
    'module': module,
    'view': view,
    'evidence': evidence.name,
    'line': line,
    'tests': tests,
    'signature': signature,
    'symbol': symbol,
  };
  factory LogicNode.fromJson(Map m) => LogicNode(
    id: m['id'],
    title: m['title'],
    kind: LogicKind.values.byName(m['kind']),
    description: m['description'],
    expression: m['expression'],
    file: m['file'],
    module: m['module'],
    view: m['view'],
    line: m['line'],
    symbol: m['symbol'] ?? '',
    signature: m['signature'] ?? '',
    evidence: LogicEvidence.values.byName(m['evidence']),
    tests: List<String>.from(m['tests']),
  );

  LogicNode withTests(List<String> files) => LogicNode(
    id: id,
    title: title,
    kind: kind,
    description: description,
    expression: expression,
    file: file,
    module: module,
    view: view,
    line: line,
    symbol: symbol,
    signature: signature,
    evidence: evidence,
    tests: files,
  );
}

class LogicEdge {
  const LogicEdge({
    required this.from,
    required this.to,
    this.label = '',
    this.evidence = LogicEvidence.pending,
  });
  final String from, to, label;
  final LogicEvidence evidence;
  (String, String, String) get key => (from, to, label);
  Map<String, dynamic> toJson() => {
    'from': from,
    'to': to,
    'label': label,
    'evidence': evidence.name,
  };
  factory LogicEdge.fromJson(Map m) => LogicEdge(
    from: m['from'],
    to: m['to'],
    label: m['label'],
    evidence: LogicEvidence.values.byName(m['evidence']),
  );
}

class LogicGraph {
  const LogicGraph({
    required this.id,
    required this.title,
    required this.revision,
    required this.nodes,
    required this.edges,
    this.author,
    this.date,
    this.example = false,
    this.partial = false,
    this.sourceRevision = '',
    this.commit = '',
    this.digests = const {},
    this.warnings = const [],
    this.filesScanned = 0,
  });

  /// [id] identifies the workspace + project + checkout; revision identifies content.
  final String id, title, revision, sourceRevision;
  final String commit;
  final Map<String, String> digests;
  final DateTime? date;
  final String? author;
  final List<LogicNode> nodes;
  final List<LogicEdge> edges;
  final bool example, partial;
  final List<String> warnings;
  final int filesScanned;
  static final _indices = Expando<Map<String, LogicNode>>();
  LogicNode? node(String id) =>
      (_indices[this] ??= {for (final n in nodes) n.id: n})[id];

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'revision': revision,
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
    'date': date?.toIso8601String(),
    'author': author,
    'example': example,
    'partial': partial,
    'sourceRevision': sourceRevision,
    'commit': commit,
    'digests': digests,
    'warnings': warnings,
    'filesScanned': filesScanned,
  };
  factory LogicGraph.fromJson(Map m) => LogicGraph(
    id: m['id'],
    title: m['title'],
    revision: m['revision'],
    nodes: [for (final v in m['nodes']) LogicNode.fromJson(v)],
    edges: [for (final v in m['edges']) LogicEdge.fromJson(v)],
    author: m['author'],
    date: DateTime.tryParse(m['date'] ?? ''),
    example: m['example'] ?? false,
    partial: m['partial'] ?? false,
    sourceRevision: m['sourceRevision'] ?? '',
    commit: m['commit'] ?? '',
    digests: Map<String, String>.from(m['digests'] ?? {}),
    warnings: List<String>.from(m['warnings'] ?? []),
    filesScanned: m['filesScanned'] ?? 0,
  );
}
