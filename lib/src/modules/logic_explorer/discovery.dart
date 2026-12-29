import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:crypto/crypto.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:path/path.dart' as p;

import 'history.dart';
export 'history.dart';
part 'logic_branches.dart';
part 'logic_impact.dart';
part 'logic_instrumentation.dart';

String _hash(Object value) =>
    sha256.convert(utf8.encode(jsonEncode(value))).toString();

class LogicTraceStep {
  const LogicTraceStep({
    required this.nodeIds,
    required this.sequence,
    this.error = false,
  });
  final List<String> nodeIds;
  final int sequence;
  final bool error;
  Map<String, dynamic> toJson() => {
    'nodeIds': nodeIds,
    'sequence': sequence,
    'error': error,
  };
}

class LogicTrace {
  const LogicTrace({
    required this.id,
    required this.revision,
    required this.steps,
  });
  final String id, revision;
  final List<LogicTraceStep> steps;
  Map<String, dynamic> toJson() => {
    'id': id,
    'revision': revision,
    'steps': [for (final s in steps) s.toJson()],
  };
  factory LogicTrace.fromJson(Map m) => LogicTrace(
    id: m['id'],
    revision: m['revision'],
    steps: [
      for (final s in m['steps'])
        LogicTraceStep(
          nodeIds: List<String>.from(s['nodeIds']),
          sequence: s['sequence'],
          error: s['error'],
        ),
    ],
  );
}

/// Per-project snapshots. Only the analyzer runs in the worker isolate.
/// Never run a checkout's scripts, load plugins or invoke its dependency resolver.
class LogicDiscovery {
  LogicDiscovery({
    required this.workspaceId,
    required this.projectId,
    required this.root,
    this.adapterRoot,
    this.folder = '',
  }) {
    if (folder.isNotEmpty &&
        (p.isAbsolute(folder) ||
            p.normalize(folder) != folder ||
            p.split(folder).any((v) => v.startsWith('.'))))
      throw ArgumentError('Invalid source folder');
    if (workspaceId.trim().isEmpty ||
        projectId.trim().isEmpty ||
        !p.isAbsolute(root) ||
        p.normalize(root) == p.rootPrefix(root)) {
      throw ArgumentError('Missing project scope');
    }
  }
  final String workspaceId, projectId, root, folder;
  final Directory? adapterRoot;
  late final String _canonicalRoot = Directory(root).resolveSymbolicLinksSync();
  late final String _scope = _hash([
    workspaceId,
    projectId,
    _canonicalRoot,
    if (folder.isNotEmpty) folder,
  ]);
  String get _key => 'logic.v1.$_scope';
  static final _fallback = <String, Map<String, dynamic>>{};
  static final _events = StreamController<(String, LogicTrace)>.broadcast();
  static final _pending = <String, Future<void>>{};

  // A background refresh must not overwrite a newer chat-triggered refresh.
  Future<T> _serial<T>(String key, Future<T> Function() fn) async {
    final previous = _pending[key];
    final done = Completer<void>();
    _pending[key] = done.future;
    try {
      await previous;
      return await fn();
    } finally {
      done.complete();
      if (_pending[key] == done.future) _pending.remove(key);
    }
  }

  Future<Map<String, dynamic>?> _get(String key) async {
    final store = KeelStore.instance;
    return store == null ? _fallback[key] : await store.get(key);
  }

  Future<void> _put(String key, Map<String, dynamic> value) async {
    final store = KeelStore.instance;
    if (store == null) {
      _fallback[key] = value;
      if (_fallback.length > 16) _fallback.remove(_fallback.keys.first);
    } else {
      await store.put(key, value);
    }
  }

  Future<LogicHistory> load({bool refresh = false}) => _serial(_key, () async {
    final cache = await _get(_key);
    final versions = <LogicGraph>[
      for (final v in cache?['versions'] ?? []) LogicGraph.fromJson(v),
    ];
    if (versions.any((v) => v.id != _scope)) {
      throw StateError('Invalid project cache');
    }
    final entries = Map<String, dynamic>.from(cache?['entries'] ?? {});
    final result = await _worker(_canonicalRoot, _scope, entries, folder);
    final graph = result.$1;
    final same =
        versions.isNotEmpty && LogicDiff.between(versions.last, graph).isEmpty;
    if (same) {
      final previous = versions.removeLast();
      versions.add(
        LogicGraph.fromJson({
          ...graph.toJson(),
          'date': previous.date?.toIso8601String(),
        }),
      );
    } else {
      versions.add(graph);
    }
    if (versions.length > 12) versions.removeAt(0);
    if (!same || cache?['source'] != graph.sourceRevision) {
      await _put(_key, {
        'entries': result.$2,
        'versions': [for (final v in versions) v.toJson()],
        'source': graph.sourceRevision,
      });
    }
    return LogicHistory(versions: versions);
  });

  Future<String> query(String query, {int limit = 3}) async {
    final history = await load();
    final graph = history.latest;
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .take(12);
    final ranked = <(int, LogicNode)>[];
    for (final n in graph.nodes) {
      final text = [
        n.id,
        n.title,
        n.expression,
        n.module,
        n.view,
      ].join(' ').toLowerCase();
      final score = terms.where(text.contains).length;
      if (score > 0 || terms.isEmpty) ranked.add((score, n));
    }
    ranked.sort((a, b) => b.$1.compareTo(a.$1));
    return jsonEncode({
      'revision': graph.revision,
      'partial': graph.partial,
      'hits': [
        for (final (_, n) in ranked.take(limit.clamp(1, 12)))
          {
            'id': n.id,
            'title': n.title,
            'expression': n.expression,
            'file': n.file,
            'line': n.line,
            'evidence': n.evidence.name,
          },
      ],
    });
  }

  String _traceKey(LogicGraph graph) {
    if (graph.id != _scope || graph.example) {
      throw ArgumentError('Invalid trace scope');
    }
    return '$_key.traces';
  }

  Future<List<LogicTrace>> traces(LogicGraph graph) async {
    await _syncAdapter(graph);
    final cache = await _get(_traceKey(graph));
    return [
      for (final t in cache?['items'] ?? [])
        if (t['revision'] == graph.revision) LogicTrace.fromJson(t),
    ];
  }

  Stream<LogicTrace> watchTraces(LogicGraph graph) {
    final key = _traceKey(graph);
    return _observe(graph, key);
  }

  /// Instrumentation passes opaque identifiers only, never payloads or user data.
  Future<void> recordTrace(LogicGraph graph, LogicTrace trace) {
    final key = _traceKey(graph);
    return _serial(key, () async {
      final snapshot = await _get(_key);
      final current = snapshot?['versions']?.last;
      if (current == null ||
          current['revision'] != graph.revision ||
          trace.revision != graph.revision ||
          !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(trace.id) ||
          trace.steps.isEmpty ||
          trace.steps.length > 512) {
        throw ArgumentError('Unknown revision or invalid trace');
      }
      final ids = LogicGraph.fromJson(current).nodes.map((n) => n.id).toSet();
      var last = -1;
      for (final s in trace.steps) {
        if (s.sequence <= last ||
            s.nodeIds.isEmpty ||
            s.nodeIds.length > 32 ||
            !s.nodeIds.every(ids.contains)) {
          throw ArgumentError('Invalid trace step');
        }
        last = s.sequence;
      }
      final data = await _get(key);
      final items = [
        trace.toJson(),
        for (final t in data?['items'] ?? [])
          if (t['id'] != trace.id || t['revision'] != trace.revision) t,
      ];
      await _put(key, {'items': items.take(16).toList()});
      _events.add((key, trace));
    });
  }
}

typedef _Scan = (LogicGraph, Map<String, dynamic>);
Future<_Scan> _worker(
  String root,
  String scope,
  Map<String, dynamic> entries,
  String folder,
) => Isolate.run(() => _scan(root, scope, entries, folder: folder));

_Scan _scan(
  String root,
  String scope,
  Map<String, dynamic> old, {
  Map<String, List<int>>? blobs,
  bool truncated = false,
  String folder = '',
}) {
  final base = Directory(root).resolveSymbolicLinksSync();
  if (base != root || base == p.rootPrefix(base)) {
    throw ArgumentError('Missing project root');
  }
  final files = <String>[];
  final warnings = <String>{};
  const ignored = {
    'node_modules',
    'build',
    'vendor',
    'target',
    'Pods',
    'dist',
    'coverage',
    'generated',
    'out',
  };
  void collect(Directory dir) {
    if (files.length >= 2000) {
      warnings.add('Límite de archivos');
      return;
    }
    final children = dir.listSync(followLinks: false)
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final child in children) {
      final name = p.basename(child.path);
      if (name.startsWith('.') || ignored.contains(name)) continue;
      if (files.length >= 2000) {
        warnings.add('Límite de archivos');
        return;
      }
      if (child is Directory) {
        collect(child);
        continue;
      }
      if (child is File &&
          const {
            '.dart',
            '.ts',
            '.tsx',
            '.js',
            '.jsx',
            '.rs',
          }.contains(p.extension(name)) &&
          !name.endsWith('.d.ts') &&
          !name.endsWith('.min.js') &&
          !name.endsWith('.g.dart') &&
          !name.endsWith('.freezed.dart')) {
        files.add(p.relative(child.path, from: base));
      }
    }
  }

  if (blobs == null) {
    final start = Directory(folder.isEmpty ? base : p.join(base, folder));
    if (start.resolveSymbolicLinksSync() != start.path)
      throw StateError('Unsupported folder alias');
    collect(start);
    if (folder.isNotEmpty && p.split(folder).first != 'test') {
      final tests = Directory(p.join(base, 'test'));
      if (tests.existsSync() &&
          tests.resolveSymbolicLinksSync() == tests.path) {
        collect(tests);
        files.removeWhere(
          (f) => p.split(f).first == 'test' && !f.endsWith('_test.dart'),
        );
      }
    }
  } else {
    files.addAll(blobs.keys);
    if (truncated) warnings.add('Comparación parcial por límite de tamaño');
  }
  files.sort((a, b) {
    int priority(String path) => _testSource(path)
        ? 0
        : RegExp(r'(domain|rule|validat|use_case|policy)').hasMatch(path)
        ? 1
        : 2;
    return priority(a) != priority(b)
        ? priority(a).compareTo(priority(b))
        : a.compareTo(b);
  });
  final entries = <String, dynamic>{};
  final nodes = <LogicNode>[];
  final edges = <LogicEdge>[];
  final tests = <String, Set<String>>{};
  final definitions = <String, List<String>>{};
  final calls = <String, String>{};
  for (final file in files) {
    late final List<int> bytes;
    if (blobs != null) {
      bytes = blobs[file]!;
    } else {
      final f = File(p.join(base, file));
      if (f.lengthSync() > 512 * 1024) {
        warnings.add('Archivo mayor a 512 KiB omitido');
        continue;
      }
      if (!p.isWithin(base, f.resolveSymbolicLinksSync())) {
        throw StateError('External file');
      }
      bytes = f.readAsBytesSync();
    }
    final digest = sha256.convert(bytes).toString();
    Map fragment;
    final dart = file.endsWith('.dart');
    if (!dart) {
      warnings.add(
        'JS, TS y Rust · detección parcial de condiciones simples por sintaxis',
      );
    }
    if (old[file]?['digest'] == digest) {
      fragment = old[file];
    } else if (!dart) {
      fragment = {
        'digest': digest,
        ..._guards(file, utf8.decode(bytes, allowMalformed: true)),
      };
    } else {
      final parse = parseString(
        content: utf8.decode(bytes, allowMalformed: true),
        throwIfDiagnostics: false,
      );
      if (parse.errors.isNotEmpty) {
        if (old[file] == null) {
          warnings.add('Archivos con errores sintácticos omitidos');
          continue;
        }
        warnings.add(
          'Error de sintaxis en $file · se conserva el último análisis válido',
        );
        fragment = old[file];
      } else {
        final visitor = _Discover(
          file,
          (offset) => parse.lineInfo.getLocation(offset).lineNumber,
        );
        parse.unit.accept(visitor);
        fragment = {'digest': digest, ...visitor.json()};
      }
    }
    entries[file] = fragment;
    if (fragment['symbols'] != null) {
      for (final s in fragment['symbols']) {
        (tests[s] ??= {}).add(file);
      }
      continue;
    }
    for (final n in fragment['nodes']) {
      final node = LogicNode.fromJson(n);
      nodes.add(node);
      if (node.kind == LogicKind.subflow || node.kind == LogicKind.view) {
        (definitions[node.symbol] ??= []).add(node.id);
      }
    }
    edges.addAll([for (final e in fragment['edges']) LogicEdge.fromJson(e)]);
    calls.addAll(Map<String, String>.from(fragment['calls']));
    if (nodes.length >= 1800) {
      warnings.add('Mapa parcial por tamaño');
      break;
    }
  }
  if (files.isEmpty) warnings.add('No se encontraron fuentes compatibles');
  for (final c in calls.entries) {
    final target = definitions[c.value];
    if (target != null && target.length == 1) {
      edges.add(
        LogicEdge(
          from: c.key,
          to: target.single,
          evidence: LogicEvidence.inferred,
          label: 'referencia',
        ),
      );
    }
  }
  final revision = _hash([
    for (final n in nodes)
      [n.id, n.kind.name, n.signature, n.expression, n.title],
    for (final e in edges) [e.from, e.to, e.label],
  ]);
  return (
    LogicGraph(
      id: scope,
      title: p.basename(base),
      revision: revision,
      digests: {for (final f in entries.keys) f: entries[f]['digest']},
      sourceRevision: _hash([
        for (final f in entries.keys) [f, entries[f]['digest']],
      ]),
      nodes: [
        for (final n in nodes)
          tests.containsKey(n.symbol)
              ? n.withTests(tests[n.symbol]!.take(12).toList())
              : n,
      ],
      edges: edges,
      date: DateTime.now().toUtc(),
      partial: warnings.isNotEmpty,
      warnings: warnings.toList(),
      filesScanned: entries.length,
    ),
    entries,
  );
}

/// AST containment and branch ownership are confirmed in source. Name resolution
/// without a full build graph remains an inference, never an execution trace.
class _Discover extends RecursiveAstVisitor<void> {
  _Discover(this.file, this.line);
  final String file;
  final int Function(int) line;
  final nodes = <LogicNode>[];
  final edges = <LogicEdge>[];
  final calls = <String, String>{};
  final symbols = <String>{};
  final counts = <String, int>{};
  String view = '', function = '', parent = '', label = '';
  bool get isTest => file.endsWith('_test.dart');

  Map<String, dynamic> json() => isTest
      ? {'symbols': symbols.toList()}
      : {
          'nodes': [for (final n in nodes) n.toJson()],
          'edges': [for (final e in edges) e.toJson()],
          'calls': calls,
        };

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (isTest) symbols.add(node.name);
  }

  String _add(
    AstNode source,
    LogicKind kind,
    String title, {
    String symbol = '',
    Expression? predicate,
    AstNode? semantic,
    LogicEvidence evidence = LogicEvidence.code,
    String detail = '',
  }) {
    final prefix = '$file#$view.$function/${kind.name}';
    final ordinal = counts.update(prefix, (i) => i + 1, ifAbsent: () => 1);
    final id = '$prefix/$ordinal';
    final parts = p.split(file);
    var expression = '';
    if (predicate != null) {
      final text = predicate.toSource();
      if (text.length < 160 &&
          !text.contains("'") &&
          !text.contains('"') &&
          !RegExp(
            'secret|token|password|authorization|apiKey',
            caseSensitive: false,
          ).hasMatch(text)) {
        expression = text;
      }
    }
    final node = LogicNode(
      id: id,
      title: title,
      kind: kind,
      line: line(source.offset),
      file: file,
      view: view,
      module: parts.length > 2 ? parts[1] : parts.first,
      symbol: symbol.isEmpty ? function : symbol,
      expression: expression,
      signature: semantic == null ? '' : _hash(semantic.toSource()),
      evidence: evidence,
      description: detail,
    );
    nodes.add(node);
    if (parent.isNotEmpty) {
      edges.add(
        LogicEdge(
          from: parent,
          to: id,
          label: label,
          evidence: LogicEvidence.code,
        ),
      );
    }
    return id;
  }

  void _under(String id, AstNode? body, [String branch = '']) {
    final previous = (parent, label);
    parent = id;
    label = branch;
    body?.accept(this);
    parent = previous.$1;
    label = previous.$2;
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final previous = view;
    view = node.namePart.typeName.lexeme;
    super.visitClassDeclaration(node);
    view = previous;
  }

  void _method(String name, FunctionBody body) {
    if (isTest) {
      body.accept(this);
      return;
    }
    final previous = function;
    function = name;
    final build = name == 'build' && view.isNotEmpty;
    final start = nodes.length;
    final id = _add(
      body,
      build ? LogicKind.view : LogicKind.subflow,
      build ? view : name,
      detail: 'Declaración en $file',
    );
    _under(id, body);
    if (nodes.length == start + 1) {
      nodes.removeLast();
      if (edges.isNotEmpty && edges.last.to == id) edges.removeLast();
    }
    function = previous;
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) =>
      _method(node.name.lexeme, node.body);
  @override
  void visitFunctionDeclaration(FunctionDeclaration node) =>
      _method(node.name.lexeme, node.functionExpression.body);

  void _branch(Expression test, AstNode yes, AstNode? no) {
    if (isTest || parent.isEmpty) return;
    final id = _add(
      test,
      LogicKind.condition,
      'Condición de $function',
      predicate: test,
      semantic: test,
      detail:
          'Si se cumple, se aplica la rama Sí. Solo se muestran ramas identificadas en código.',
    );
    _under(id, yes, 'Sí');
    _under(id, no, 'No');
  }

  // A guard that exits its method has an implicit false branch. Preserve
  // that dependency instead of treating the rest of the function as parallel.
  @override
  void visitBlock(Block node) {
    if (isTest || parent.isEmpty) {
      super.visitBlock(node);
      return;
    }
    final original = (parent, label);
    for (final statement in node.statements) {
      if (statement is IfStatement &&
          statement.elseStatement == null &&
          statement.caseClause == null) {
        final then = statement.thenStatement;
        final exit = then is Block ? then.statements.lastOrNull : then;
        if (exit is ReturnStatement ||
            exit is ExpressionStatement && exit.expression is ThrowExpression) {
          final test = statement.expression;
          final id = _add(
            test,
            LogicKind.condition,
            'Condición de $function',
            predicate: test,
            semantic: test,
            detail: 'La rama Sí interrumpe esta función. La rama No continúa.',
          );
          _under(id, then, 'Sí');
          parent = id;
          label = 'No';
          continue;
        }
      }
      statement.accept(this);
      if (statement is ReturnStatement ||
          statement is ExpressionStatement &&
              statement.expression is ThrowExpression) {
        break;
      }
    }
    parent = original.$1;
    label = original.$2;
  }

  @override
  void visitIfStatement(IfStatement node) =>
      _branch(node.expression, node.thenStatement, node.elseStatement);
  @override
  void visitConditionalExpression(ConditionalExpression node) =>
      _branch(node.condition, node.thenExpression, node.elseExpression);

  @override
  void visitNamedArgument(NamedArgument node) {
    final name = node.name.lexeme;
    if (!isTest && parent.isNotEmpty && RegExp(r'^on[A-Z]').hasMatch(name)) {
      final expr = node.argumentExpression;
      final owner = node.parent?.parent;
      final widget = owner is MethodInvocation
          ? owner.methodName.name
          : owner is InstanceCreationExpression
          ? owner.constructorName.toSource()
          : '';
      final id = _add(
        node,
        LogicKind.component,
        '$widget · $name',
        detail: 'Interacción declarada en $view',
      );
      final event = _addEvent(id, node, name);
      if (expr is SimpleIdentifier) {
        calls[event] = expr.name;
      }
      _under(event, expr);
      return;
    }
    super.visitNamedArgument(node);
  }

  String _addEvent(String component, NamedArgument node, String name) {
    final previous = (parent, label);
    parent = component;
    label = '';
    final id = _add(
      node,
      LogicKind.event,
      name,
      semantic: node.argumentExpression is SimpleIdentifier
          ? node.argumentExpression
          : null,
    );
    parent = previous.$1;
    label = previous.$2;
    return id;
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (isTest || parent.isEmpty) {
      super.visitMethodInvocation(node);
      return;
    }
    final name = node.methodName.name;
    final kind = switch (name) {
      'push' ||
      'go' ||
      'pop' ||
      'pushNamed' ||
      'replace' => LogicKind.navigation,
      'get' ||
      'post' ||
      'patch' ||
      'put' ||
      'delete' ||
      'request' => LogicKind.api,
      'save' ||
      'insert' ||
      'write' ||
      'update' ||
      'persist' => LogicKind.persistence,
      'emit' || 'setState' || 'notifyListeners' => LogicKind.state,
      'send' || 'notify' || 'showSnackBar' => LogicKind.notification,
      'listen' || 'then' => LogicKind.asyncEvent,
      'wait' => LogicKind.parallel,
      _ => LogicKind.action,
    };
    if (RegExp(r'^[A-Z]').hasMatch(name) ||
        {'debugPrint', 'print', 'log', 'toString'}.contains(name)) {
      super.visitMethodInvocation(node);
      return;
    }
    final id = _add(
      node,
      kind,
      name,
      symbol: name,
      evidence: kind == LogicKind.action
          ? LogicEvidence.code
          : LogicEvidence.inferred,
      detail:
          'Llamada desde $function. El tipo de servicio requiere confirmar el receptor.',
      semantic: node.argumentList,
    );
    calls[id] = name;
    _under(id, node.argumentList);
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    final expr = node.expression;
    if (!isTest && parent.isNotEmpty && expr == null) {
      _add(node, LogicKind.result, 'Salir de $function');
      return;
    }
    if (isTest ||
        parent.isEmpty ||
        expr == null ||
        function == 'build' ||
        expr is ConditionalExpression) {
      super.visitReturnStatement(node);
      return;
    }
    if (expr is MethodInvocation) {
      expr.accept(this);
      return;
    }
    if (expr is BinaryExpression) {
      _add(
        expr,
        LogicKind.rule,
        'Regla de $function',
        predicate: expr,
        semantic: expr,
      );
      return;
    }
    final id = _add(
      node,
      LogicKind.result,
      'Resultado de $function',
      semantic: expr,
      predicate: expr is Literal || expr is SimpleIdentifier ? expr : null,
    );
    _under(id, expr);
  }

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    final expr = node.expression;
    if (!isTest && parent.isNotEmpty && expr is BinaryExpression) {
      _add(
        expr,
        LogicKind.rule,
        'Regla de $function',
        predicate: expr,
        semantic: expr,
      );
      return;
    }
    super.visitExpressionFunctionBody(node);
  }

  @override
  void visitThrowExpression(ThrowExpression node) {
    if (!isTest && parent.isNotEmpty) {
      _add(
        node,
        LogicKind.error,
        'Error en $function',
        semantic: node.expression,
      );
    }
  }
}

bool _testSource(String file) =>
    file.endsWith('_test.dart') ||
    RegExp(r'\.(spec|test)\.[jt]sx?$').hasMatch(file) ||
    p.split(file).contains('__tests__');

/// Conservative non-Dart fallback. Only capture simple numeric and boolean
/// guards. Mask quoted strings and comments before examining identifiers.
/// No call resolution, relationship or runtime evidence is assumed.
Map<String, dynamic> _guards(String file, String source) {
  final rust = file.endsWith('.rs');
  final masked = StringBuffer();
  var blockDepth = 0;
  var quote = 0;
  for (var i = 0; i < source.length; i++) {
    final c = source.codeUnitAt(i);
    final next = i + 1 < source.length ? source.codeUnitAt(i + 1) : 0;
    if (blockDepth > 0) {
      if (c == 42 && next == 47) {
        blockDepth--;
        i++;
        masked.write('  ');
        continue;
      }
      if (rust && c == 47 && next == 42) {
        blockDepth++;
        i++;
        masked.write('  ');
        continue;
      }
      masked.write(c == 10 ? '\n' : ' ');
    } else if (quote != 0) {
      if (c == 92 && next != 0) {
        i++;
        masked.write(next == 10 ? ' \n' : '  ');
        continue;
      }
      if (c == quote) quote = 0;
      masked.write(c == 10 ? '\n' : ' ');
    } else if (c == 47 && next == 42) {
      blockDepth++;
      i++;
      masked.write('  ');
    } else if (c == 47 && next == 47) {
      final end = source.indexOf('\n', i);
      if (end < 0) break;
      i = end;
      masked.writeln();
    } else if (c == 34 || c == 39 || c == 96) {
      quote = c;
      masked.write('#');
    } else {
      masked.writeCharCode(c);
    }
  }
  final clean = masked.toString();
  if (_testSource(file)) {
    return {
      'symbols': RegExp(
        r'\b[A-Za-z_]\w*\b',
      ).allMatches(clean).map((m) => m[0]!).toSet().toList(),
    };
  }
  final nodes = <Map<String, dynamic>>[];
  final counts = <String, int>{};
  const predicate =
      r'([A-Za-z_]\w*(?:\.\w+)*)\s*(>=|<=|==|!=|>|<)\s*(-?\d+(?:\.\d+)?|true|false)';
  final pattern = RegExp(r'\bif\s*\(\s*' + predicate + r'\s*\)');
  final plain = RegExp(r'\bif\s+' + predicate + r'\s*\{');
  final excluded = RegExp(
    r'secret|token|password|authorization|apiKey',
    caseSensitive: false,
  );
  var line = 0;
  for (final text in const LineSplitter().convert(clean)) {
    line++;
    for (final match in [
      ...pattern.allMatches(text),
      if (rust) ...plain.allMatches(text),
    ]) {
      final name = match[1]!;
      if (excluded.hasMatch(name)) continue;
      final count = counts.update(name, (i) => i + 1, ifAbsent: () => 1);
      final expression = '$name ${match[2]} ${match[3]}';
      nodes.add(
        LogicNode(
          id: '$file#guard/$name/$count',
          kind: LogicKind.condition,
          title: 'Condición de $name',
          file: file,
          module: p.dirname(file),
          expression: expression,
          line: line,
          symbol: name,
          evidence: LogicEvidence.inferred,
          description:
              'Identificada por patrón sintáctico. Efectos y rutas pendientes de verificación.',
        ).toJson(),
      );
    }
  }
  return {'nodes': nodes, 'edges': [], 'calls': {}};
}
