part of 'workspace_tools.dart';

/// A provider sample, with tool tokens reported as a subset of input/output.
/// Values exclude generationTokens (the additional cost of making a recipe).
class WorkspaceToolSample {
  WorkspaceToolSample({
    required this.task,
    required this.model,
    required this.revision,
    required this.cache,
    required this.inputTokens,
    required this.outputTokens,
    required this.toolTokens,
    required this.modelCalls,
    this.generationTokens = 0,
  }) {
    if ([task, model, revision, cache].any((s) => s.trim().isEmpty) ||
        [
          inputTokens,
          outputTokens,
          toolTokens,
          modelCalls,
          generationTokens,
        ].any((n) => n < 0) ||
        toolTokens > inputTokens + outputTokens) {
      throw ArgumentError('Incomplete or inconsistent provider sample');
    }
  }
  final String task, model, revision, cache;
  final int inputTokens, outputTokens, toolTokens, modelCalls, generationTokens;
  int get total => inputTokens + outputTokens + generationTokens;
  int? savingsAgainst(WorkspaceToolSample? baseline) {
    if (baseline == null ||
        (task, model, revision, cache) !=
            (
              baseline.task,
              baseline.model,
              baseline.revision,
              baseline.cache,
            )) {
      return null;
    }
    return baseline.total - total;
  }
}

/// Persist only scoped counters and bounded evidence, never arguments,
/// provider prompts, output text, task names, or credentials.
class _Usage {
  int runs = 0, errors = 0, elapsedMs = 0;
  int modelCalls = 0,
      inputTokens = 0,
      outputTokens = 0,
      toolTokens = 0,
      generationTokens = 0;
  int? estimatedSavings;
  final successes = <String, int>{};
  final evidence = <Map<String, dynamic>>[];
  bool metricsUnavailable = false;
  int get reuses => successes.values.fold(0, (n, count) => n + count - 1);
  Map<String, dynamic> get summary => {
    'runs': runs,
    'errors': errors,
    'reuses': reuses,
    'localRuns': runs,
    'modelCalls': modelCalls,
    'inputTokens': inputTokens,
    'outputTokens': outputTokens,
    'toolTokens': toolTokens,
    'generationTokens': generationTokens,
    'elapsedMs': elapsedMs,
    'estimatedSavings': estimatedSavings,
    'metricsUnavailable': metricsUnavailable,
  };
  Map<String, dynamic> toJson() => {
    ...summary,
    'successes': Map.of(successes),
    'evidence': evidence.toList(),
  };

  void observe(WorkspaceToolSample sample, WorkspaceToolSample? baseline) {
    inputTokens += sample.inputTokens;
    outputTokens += sample.outputTokens;
    generationTokens += sample.generationTokens;
    modelCalls += sample.modelCalls;
    toolTokens += sample.toolTokens;
    estimatedSavings = sample.savingsAgainst(baseline);
  }

  void track(
    WorkspaceTool tool,
    bool ok,
    int ms,
    bool generated, {
    bool official = false,
    String? revision,
    String? selection,
  }) {
    runs++;
    elapsedMs += ms;
    final id = tool.id;
    if (ok) {
      successes.update(id, (n) => n + 1, ifAbsent: () => 1);
    } else {
      errors++;
    }
    evidence.insert(0, {
      'sequence': runs,
      'date': DateTime.now().toUtc().toIso8601String(),
      'id': id,
      'origin': tool.origin,
      'version': tool.version,
      'ok': ok,
      'elapsedMs': ms,
      'revision': ?revision,
      if (selection != null)
        'reason': selection
      else
        'reason': official
            ? 'official'
            : generated
            ? 'generated'
            : tool.origin == 'generated'
            ? 'reuse'
            : tool.origin == 'team'
            ? 'team'
            : 'direct',
    });
    if (evidence.length > 50) evidence.removeLast();
  }

  void restore(Map<String, dynamic>? row) {
    if (row == null) return;
    runs = row['runs'] as int;
    errors = row['errors'] as int;
    elapsedMs = row['elapsedMs'] as int;
    inputTokens = row['inputTokens'] ?? 0;
    outputTokens = row['outputTokens'] ?? 0;
    toolTokens = row['toolTokens'] ?? 0;
    modelCalls = row['modelCalls'] ?? 0;
    generationTokens = row['generationTokens'] ?? 0;
    estimatedSavings = row['estimatedSavings'];
    successes
      ..clear()
      ..addAll(Map<String, int>.from(row['successes']));
    evidence
      ..clear()
      ..addAll(
        (row['evidence'] as List? ?? const [])
            .take(50)
            .map((e) => Map<String, dynamic>.from(e)),
      );
  }
}
