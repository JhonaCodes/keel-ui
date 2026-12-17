import 'package:flutter/material.dart';

import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/model/engine_chain.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/model_catalog_viewmodel.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/provider_credential_card.dart';

/// Edits an ordered list of engines: add, remove, move up or down, and the
/// provider, model and effort of each one. It shows [engines] and reports
/// every edit through [onChanged]; the form that opens it keeps the list.
///
/// With [includesPrimary] the first row is the engine that runs the turn (a
/// workflow step's own chain); otherwise every row is a fallback.
class EngineChainEditor extends StatelessWidget {
  const EngineChainEditor({
    super.key,
    required this.engines,
    required this.onChanged,
    this.includesPrimary = false,
    this.catalog,
  });

  final List<AgentEngine> engines;
  final ValueChanged<List<AgentEngine>> onChanged;
  final bool includesPrimary;

  /// The model catalog to read: the shared one, unless a test hands its own.
  final RemoteModelCatalog? catalog;

  EngineChain get _chain => EngineChain(engines);

  List<AgentProvider> _providers({AgentProvider? keep}) =>
      catalog?.providers(keep: keep) ??
      ModelCatalogService.instance.notifier.providers(keep: keep);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(
          includesPrimary ? t.engineChainStepTitle : t.engineChainTitle,
          style: textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(t.engineChainHelp, style: textTheme.bodySmall),
        const SizedBox(height: 10),
        if (engines.isEmpty)
          Text(
            includesPrimary ? t.engineChainStepEmpty : t.engineChainEmpty,
            style: textTheme.bodySmall,
          ),
        ...engines.indexed.map(
          (entry) => _EngineRow(
            chain: _chain,
            index: entry.$1,
            includesPrimary: includesPrimary,
            providers: _providers(keep: entry.$2.provider),
            catalog: catalog,
            onChanged: onChanged,
          ),
        ),
        Align(
          alignment: .centerLeft,
          child: TextButton.icon(
            onPressed: () =>
                onChanged(_chain.adding(_providers().first).engines),
            icon: const Icon(Icons.add),
            label: Text(t.engineChainAdd),
          ),
        ),
      ],
    );
  }
}

/// One engine of the chain. Stateful only to keep its provider's model list
/// loading while the row rebuilds.
class _EngineRow extends StatefulWidget {
  const _EngineRow({
    required this.chain,
    required this.index,
    required this.includesPrimary,
    required this.providers,
    required this.onChanged,
    this.catalog,
  });

  final EngineChain chain;
  final int index;
  final bool includesPrimary;
  final List<AgentProvider> providers;
  final ValueChanged<List<AgentEngine>> onChanged;
  final RemoteModelCatalog? catalog;

  @override
  State<_EngineRow> createState() => _EngineRowState();
}

class _EngineRowState extends State<_EngineRow> {
  late Future<List<AgentModelOption>> _models = _load(_engine.provider);

  AgentEngine get _engine => widget.chain.engines[widget.index];

  Future<List<AgentModelOption>> _load(AgentProvider provider) =>
      widget.catalog?.load(provider) ??
      ModelCatalogService.instance.notifier.load(provider);

  @override
  void didUpdateWidget(covariant _EngineRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.chain.engines[oldWidget.index].provider;
    if (previous != _engine.provider) _models = _load(_engine.provider);
  }

  void _emit(EngineChain next) => widget.onChanged(next.engines);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final engine = _engine;
    final chain = widget.chain;
    final index = widget.index;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 2, 2, 12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _EngineRowHeader(
            label: switch ((widget.includesPrimary, index)) {
              (true, 0) => t.engineChainPrimary,
              (true, _) => t.engineChainFallback(index),
              (false, _) => t.engineChainFallback(index + 1),
            },
            onMoveUp: chain.canMoveUp(index)
                ? () => _emit(chain.movingUp(index))
                : null,
            onMoveDown: chain.canMoveDown(index)
                ? () => _emit(chain.movingDown(index))
                : null,
            onRemove: () => _emit(chain.removingAt(index)),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                _ProviderField(
                  provider: engine.provider,
                  providers: widget.providers,
                  onChanged: (provider) =>
                      _emit(chain.withProviderAt(index, provider)),
                ),
                const SizedBox(height: 10),
                _ModelAndEffortFields(
                  engine: engine,
                  models: _models,
                  onModel: (model) => _emit(chain.withModelAt(index, model)),
                  onEffort: (effort) =>
                      _emit(chain.withEffortAt(index, effort)),
                ),
                if (engine.provider.requiresApiKey) ...[
                  const SizedBox(height: 10),
                  ProviderCredentialCard(
                    provider: engine.provider,
                    compact: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EngineRowHeader extends StatelessWidget {
  const _EngineRowHeader({
    required this.label,
    required this.onRemove,
    this.onMoveUp,
    this.onMoveDown,
  });

  final String label;
  final VoidCallback onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
        IconButton(
          tooltip: t.engineChainMoveUp,
          onPressed: onMoveUp,
          icon: const Icon(Icons.arrow_upward),
        ),
        IconButton(
          tooltip: t.engineChainMoveDown,
          onPressed: onMoveDown,
          icon: const Icon(Icons.arrow_downward),
        ),
        IconButton(
          tooltip: t.engineChainRemove,
          onPressed: onRemove,
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }
}

class _ProviderField extends StatelessWidget {
  const _ProviderField({
    required this.provider,
    required this.providers,
    required this.onChanged,
  });

  final AgentProvider provider;
  final List<AgentProvider> providers;
  final ValueChanged<AgentProvider> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<AgentProvider>(
      // Keyed by value: the field reads its initial value only once.
      key: ValueKey(provider),
      initialValue: provider,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context).engineChainProviderLabel,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
        ),
      ),
      items: [
        ...providers.map(
          (option) =>
              DropdownMenuItem(value: option, child: Text(option.label)),
        ),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

class _ModelAndEffortFields extends StatelessWidget {
  const _ModelAndEffortFields({
    required this.engine,
    required this.models,
    required this.onModel,
    required this.onEffort,
  });

  final AgentEngine engine;
  final Future<List<AgentModelOption>> models;
  final ValueChanged<String> onModel;
  final ValueChanged<String> onEffort;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
    );
    return FutureBuilder<List<AgentModelOption>>(
      // Keyed by provider: a FutureBuilder keeps the previous future's data
      // while the next one loads.
      key: ValueKey(engine.provider),
      future: models,
      builder: (context, snapshot) {
        final options = engine.modelChoices(snapshot.data);
        return Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<String>(
                key: ValueKey((engine.provider, engine.model, options.length)),
                initialValue: engine.model,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: t.labelModelWithProvider(engine.provider.label),
                  border: border,
                ),
                items: [
                  ...options.map(
                    (option) => DropdownMenuItem(
                      value: option.alias,
                      child: Text(option.label, overflow: .ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) onModel(value);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                key: ValueKey((engine.model, engine.effort)),
                initialValue: engine.effort,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: t.engineChainEffortLabel,
                  border: border,
                ),
                items: [
                  ...engine
                      .effortChoices(options)
                      .map(
                        (level) => DropdownMenuItem(
                          value: level,
                          child: Text(effortLabel(level), overflow: .ellipsis),
                        ),
                      ),
                ],
                onChanged: (value) {
                  if (value != null) onEffort(value);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
