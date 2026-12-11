import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/user_shell_path.dart';
import 'package:keel_core/integrations/llm/codex/codex_binary.dart';

import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/model_catalog_state.dart';
import 'package:keel_core/modules/agents/service/model_catalog_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/integrations/llm/llm_keel_ui_wiring.dart';

/// Thin mirror over [ModelCatalogStore] (keel_core): the real catalog logic
/// lives there so keel-server can run it without Flutter.
class ModelCatalogViewModel extends StoreMirrorViewModel<ModelCatalogState> {
  ModelCatalogViewModel() : super(ModelCatalogStore.instance);

  Future<List<AgentModelOption>> load(
    AgentProvider provider, {
    bool force = false,
  }) => ModelCatalogStore.instance.load(provider, force: force);

  /// The providers a picker offers: one that can't run here is left out,
  /// unless it is [keep], the value the picker starts at.
  List<AgentProvider> providers({AgentProvider? keep}) =>
      ModelCatalogStore.instance.providers(keep: keep);

  /// Providers with a local runner or an API key available in this install.
  Future<List<AgentProvider>> configuredProviders() async {
    final candidates = providers();
    final configured = await Future.wait(candidates.map(_isConfigured));
    return [
      for (final (index, provider) in candidates.indexed)
        if (configured[index]) provider,
    ];
  }

  Future<bool> _isConfigured(AgentProvider provider) async {
    if (provider.secretName case final secret?) {
      return (await resolveLlmSecret(secret))?.trim().isNotEmpty ?? false;
    }
    return switch (provider) {
      AgentProvider.codex => await CodexBinary.locate() != null,
      AgentProvider.claude || AgentProvider.openCode =>
        await UserShellPath.locate(provider.alias) != null,
      _ => true,
    };
  }

  Future<String> effortFor(
    AgentProvider provider,
    String model,
    String effort,
  ) => ModelCatalogStore.instance.effortFor(provider, model, effort);
}

mixin ModelCatalogService {
  static final ReactiveNotifier<ModelCatalogViewModel> instance =
      ReactiveNotifier<ModelCatalogViewModel>(ModelCatalogViewModel.new);
}
