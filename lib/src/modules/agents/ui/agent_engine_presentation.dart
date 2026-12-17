import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';

extension AgentEnginePresentation on AgentEngine {
  /// «Sonnet · Normal · Claude». Codex reads its effort from its own config,
  /// so its label carries none.
  String toEngineLabel() {
    final level = provider == AgentProvider.codex
        ? ''
        : ' · ${effortLabel(effort)}';
    return '${modelLabelFor(provider, model)}$level · ${provider.label}';
  }
}

extension AgentEngineChainPresentation on List<AgentEngine> {
  /// The engines in the order they are tried, or [none] when there are none.
  String toChainLabel({required String none}) => switch (this) {
    [] => none,
    _ => map((engine) => engine.toEngineLabel()).join(' › '),
  };
}
