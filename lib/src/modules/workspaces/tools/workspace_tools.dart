import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:path/path.dart' as p;

part 'catalog.dart';
part 'native.dart';
part 'recipes.dart';
part 'team_adapter.dart';
part 'usage.dart';

/// A single verified binding. On reassignment construct a new instance.
/// No workspace credentials or user input are stored in the global catalog.
class WorkspaceTools {
  WorkspaceTools({
    required this.workspaceId,
    required this.projectId,
    required this.root,
    this.teamRoot,
    this.teamRevision,
    this.allowNetwork = false,
    this.expectedRepository,
    Set<String>? allowed,
    KeelStore? store,
    this.teamRunner,
    this.teamApprovals = const {},
  }) : allowed = allowed == null ? null : Set.unmodifiable(allowed),
       _store = store ?? KeelStore.instance;

  final String workspaceId, projectId, root;
  final String? teamRoot, teamRevision, expectedRepository;
  final bool allowNetwork;
  final Set<String>? allowed;
  final KeelStore? _store;
  final WorkspaceTeamRunner? teamRunner;
  final Map<String, String> teamApprovals;
  final _entries = <String, WorkspaceTool>{};
  final _usage = _Usage();
  String get _scope =>
      base64Url.encode(utf8.encode(jsonEncode([workspaceId, projectId])));
  String get _metricKey => 'workspace_tool_metrics_v1_$_scope';
  Future<void>? _loading;

  Future<void> load() =>
      _loading ??= _initialize().onError((Object error, StackTrace trace) {
        _loading = null;
        Error.throwWithStackTrace(error, trace);
      });

  Future<void> _initialize() async {
    if (workspaceId.trim().isEmpty ||
        projectId.trim().isEmpty ||
        !p.isAbsolute(root)) {
      throw ArgumentError('Workspace, project and absolute root required.');
    }
    final entries = <WorkspaceTool>[
      ..._nativeTools,
      if (teamRoot != null) ...await _teamTools(teamRoot!, teamRevision),
      ...await _recipes(_store),
    ];
    _entries.clear();
    for (final entry in entries) {
      if (_authorized(entry)) _entries[entry.id] = entry;
    }
    _usage.restore(await _store?.get(_metricKey));
  }

  bool _authorized(WorkspaceTool t) =>
      (allowed == null || allowed!.contains(t.id)) &&
      (allowNetwork || t.risk != 'network');

  List<WorkspaceTool> get catalog => List.unmodifiable(_entries.values);
  Map<String, dynamic> get metrics => _usage.summary;
  List<Map<String, dynamic>> get evidence => [
    for (final record in _usage.evidence) Map.of(record),
  ];

  /// Attach actual provider usage independently of the local invocation.
  /// Savings refer to the last sample only, with comparable baseline.
  Future<void> recordUsage(
    WorkspaceToolSample sample, {
    WorkspaceToolSample? baseline,
  }) async {
    await load();
    await _record(() => _usage.observe(sample, baseline));
  }

  List<WorkspaceTool> search(String query) =>
      WorkspaceTool.rank(_entries.values, query);
  Map<String, dynamic>? describe(String id) => _entries[id]?.toJson();

  /// Direct lookup/execution never falls through to an LLM or a second tool
  /// after an ambiguous failure. Resolution is scoped before suggestions.
  Future<Map<String, dynamic>> run(String id, Map<String, dynamic> args) async {
    await load();
    final watch = Stopwatch()..start();
    WorkspaceTool? tool;
    var ok = false;
    var generated = false;
    try {
      tool = _entries[id];
      if (tool == null && _templates.containsKey(id)) {
        final proposed = _templates[id]!;
        if (!_authorized(proposed) ||
            !_entries.containsKey('catalog.generate')) {
          throw const _Rejected('Unavailable tool');
        }
        proposed.validate(args);
        tool = await _generate(id);
        generated = true;
      }
      if (tool == null) throw const _Rejected('Unavailable tool');
      tool.validate(args);
      final Object result;
      if (tool.id == 'catalog.generate') {
        final made = await _generate(args['kind']);
        result = made.toJson();
      } else if (tool.origin == 'generated') {
        result = _interpret(tool, args);
      } else if (tool.origin == 'team') {
        result = await _executeTeam(this, tool, args);
      } else {
        result = await _native(this, tool.id, args);
      }
      ok = true;
      return {
        'ok': true,
        'tool': id,
        'version': tool.version,
        'origin': tool.origin,
        'result': result,
      };
    } on _Rejected catch (e) {
      return {'ok': false, 'tool': id, 'error': e.reason};
    } on Object {
      return {
        'ok': false,
        'tool': id,
        'error':
            'Tool failed. Check the project, permissions and local dependencies.',
      };
    } finally {
      if (tool != null) {
        watch.stop();
        final completed = tool;
        await _record(
          () =>
              _usage.track(completed, ok, watch.elapsedMilliseconds, generated),
        );
      }
    }
  }

  /// Restore a known recipe without evaluating or registering foreign input.
  Future<bool> activateRecipe(String id, String version) async {
    await load();
    final candidate =
        id == _previousSummary.id && version == _previousSummary.version
        ? _previousSummary
        : _templates[id];
    if (candidate == null ||
        candidate.version != version ||
        !_authorized(candidate) ||
        !_entries.containsKey('catalog.generate')) {
      return false;
    }
    try {
      await _publish(candidate, _store);
      _entries[id] = candidate;
      return true;
    } on _Rejected {
      return false;
    }
  }

  Future<WorkspaceTool> _generate(String kind) async {
    final existing = _entries[kind];
    if (existing != null) return existing;
    final template = _templates[kind];
    if (template == null || !_authorized(template)) {
      throw const _Rejected('Unsupported recipe.');
    }
    await _publish(template, _store);
    return _entries[kind] = template;
  }

  Future<void> _record(void Function() capture) => _serialize(() async {
    try {
      _usage.restore(await _store?.get(_metricKey));
      capture();
      await _store?.put(_metricKey, _usage.toJson());
    } on Object {
      // An unavailable metrics store must never cause a duplicate execution.
      _usage.metricsUnavailable = true;
    }
  });
}

final class _Rejected implements Exception {
  const _Rejected(this.reason);
  final String reason;
}

Future<void> _lastWrite = Future<void>.value();
Future<T> _serialize<T>(Future<T> Function() fn) {
  final write = _lastWrite.then((_) => fn());
  _lastWrite = write.then<void>((_) {}, onError: (Object _) {});
  return write;
}
