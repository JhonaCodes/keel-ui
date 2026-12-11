import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:logger_rs/logger_rs.dart';

typedef KeelAiDefaults = ({
  AgentProvider provider,
  String model,
  String effort,
});

/// A local preference shared by all Keel AI conversations in the main engine.
class KeelAiDefaultsStore {
  static final instance = KeelAiDefaultsStore();
  static const _key = 'keel_ai_defaults';

  KeelAiDefaults? _current;
  KeelAiDefaults? get current => _current;

  Future<void> restore() async {
    try {
      final data = await KeelStore.instance!.get(_key);
      final provider = data?['provider'];
      final model = data?['model'];
      final effort = data?['effort'];
      if (provider is String && model is String && effort is String) {
        final known = AgentProvider.tryFromAlias(provider);
        if (known != null)
          _current = (provider: known, model: model, effort: effort);
      }
    } catch (error) {
      Log.w('Could not load Keel AI defaults: $error');
    }
  }

  Future<void> save(KeelAiDefaults defaults) async {
    await KeelStore.instance!.put(_key, {
      'provider': defaults.provider.alias,
      'model': defaults.model,
      'effort': defaults.effort,
    });
    _current = defaults;
  }
}
