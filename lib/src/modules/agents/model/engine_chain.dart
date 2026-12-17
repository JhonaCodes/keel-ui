import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_core/shared/collection_equality.dart';

/// An ordered list of engines while a form edits it: the fallbacks of an
/// agent or of a project member, or the whole chain of a workflow step. Every
/// edit returns a new chain, so the form only keeps the result.
///
/// Transient: keel_core receives and stores the plain [engines] list, never
/// this object, so it carries no JSON.
class EngineChain {
  const EngineChain(this.engines);

  final List<AgentEngine> engines;

  bool canMoveUp(int index) => index > 0 && index < engines.length;

  bool canMoveDown(int index) => index >= 0 && index < engines.length - 1;

  /// A new last engine on [provider], with that provider's default model.
  EngineChain adding(AgentProvider provider) => EngineChain([
    ...engines,
    AgentEngine(
      provider: provider,
      model: defaultModelFor(provider),
      effort: kDefaultEffortAlias,
    ),
  ]);

  EngineChain removingAt(int index) =>
      EngineChain([...engines]..removeAt(index));

  /// [index] one place earlier: it is tried before the one it passes.
  EngineChain movingUp(int index) =>
      canMoveUp(index) ? _swapping(index, index - 1) : this;

  EngineChain movingDown(int index) =>
      canMoveDown(index) ? _swapping(index, index + 1) : this;

  /// No model name is shared between providers, so the model goes back to
  /// the new provider's default; the effort stays.
  EngineChain withProviderAt(int index, AgentProvider provider) => _replacing(
    index,
    (engine) =>
        engine.copyWith(provider: provider, model: defaultModelFor(provider)),
  );

  EngineChain withModelAt(int index, String model) =>
      _replacing(index, (engine) => engine.copyWith(model: model));

  EngineChain withEffortAt(int index, String effort) =>
      _replacing(index, (engine) => engine.copyWith(effort: effort));

  EngineChain _replacing(
    int index,
    AgentEngine Function(AgentEngine engine) change,
  ) => EngineChain([
    for (final (position, engine) in engines.indexed)
      position == index ? change(engine) : engine,
  ]);

  EngineChain _swapping(int from, int to) => EngineChain([
    for (final (position, engine) in engines.indexed)
      switch (position) {
        _ when position == from => engines[to],
        _ when position == to => engines[from],
        _ => engine,
      },
  ]);

  EngineChain copyWith({List<AgentEngine>? engines}) =>
      EngineChain(engines ?? this.engines);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EngineChain && CollectionEquality.list(engines, other.engines);

  @override
  int get hashCode => Object.hashAll(engines);
}

extension AgentEngineChoices on AgentEngine {
  /// The models a picker offers: [loaded] or, while it loads, the built-in
  /// list, always with the stored model so one its CLI stopped listing
  /// stays selectable.
  List<AgentModelOption> modelChoices(List<AgentModelOption>? loaded) =>
      (loaded ?? modelOptionsFor(provider)).including(provider, model);

  /// The levels [models] lists for this model, or the standard ones, always
  /// with the stored level.
  List<String> effortChoices(List<AgentModelOption> models) {
    final levels = switch (models.effortsOf(model)) {
      [] => [for (final level in kEffortLevels) level.alias],
      final listed => listed,
    };
    return levels.contains(effort) ? levels : [...levels, effort];
  }
}
