import 'package:flutter/material.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/model_catalog_viewmodel.dart';
import 'package:keel_ui/src/modules/assistant/repository/keel_ai_defaults_store.dart';

Future<void> showKeelAiDefaultsDialog(
  BuildContext context, {
  required KeelAiDefaults? initial,
}) {
  final catalog = ModelCatalogService.instance.notifier;
  return showDialog<void>(
    context: context,
    builder: (_) => KeelAiDefaultsDialog(
      initial: initial,
      providers: catalog.configuredProviders,
      models: catalog.load,
      onSave: KeelAiDefaultsStore.instance.save,
    ),
  );
}

class KeelAiDefaultsDialog extends StatefulWidget {
  const KeelAiDefaultsDialog({
    super.key,
    required this.initial,
    required this.providers,
    required this.models,
    required this.onSave,
  });

  final KeelAiDefaults? initial;
  final Future<List<AgentProvider>> Function() providers;
  final Future<List<AgentModelOption>> Function(AgentProvider) models;
  final Future<void> Function(KeelAiDefaults) onSave;

  @override
  State<KeelAiDefaultsDialog> createState() => _KeelAiDefaultsDialogState();
}

class _KeelAiDefaultsDialogState extends State<KeelAiDefaultsDialog> {
  late final _providers = _loadProviders();
  Future<List<AgentModelOption>>? _models;
  AgentProvider? _provider;
  String? _model;
  String? _effort;
  bool _saving = false;
  bool _saveFailed = false;

  Future<List<AgentProvider>> _loadProviders() async {
    final providers = await widget.providers();
    final initial = widget.initial;
    if (mounted && initial != null && providers.contains(initial.provider)) {
      _provider = initial.provider;
      _model = initialModelFor(initial.provider, initial.model);
      _effort = initial.effort;
      _models = widget.models(initial.provider);
    }
    return providers;
  }

  void _selectProvider(AgentProvider? provider) {
    if (provider == null || provider == _provider) return;
    setState(() {
      _provider = provider;
      _model = null;
      _effort = null;
      _models = widget.models(provider);
    });
  }

  Future<void> _save(KeelAiDefaults defaults) async {
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.onSave(defaults);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AgentProvider>>(
      future: _providers,
      builder: (context, providers) {
        return FutureBuilder<List<AgentModelOption>>(
          key: ValueKey(_provider),
          future: _models,
          builder: (context, models) => _buildDialog(providers, models),
        );
      },
    );
  }

  Widget _buildDialog(
    AsyncSnapshot<List<AgentProvider>> providerSnapshot,
    AsyncSnapshot<List<AgentModelOption>> modelSnapshot,
  ) {
    final t = AppLocalizations.of(context);
    final providers = providerSnapshot.data;
    final provider = _provider;
    final models = {
      for (final model in modelSnapshot.data ?? <AgentModelOption>[])
        model.alias: model,
    };
    final model = models[_model] ?? models.values.firstOrNull;
    final efforts = switch (model) {
      null => const <String>[],
      _ when model.efforts.isNotEmpty => model.efforts.toSet().toList(),
      _
          when provider == AgentProvider.openCode ||
              provider == AgentProvider.liteRt ||
              (provider == AgentProvider.codex && model.alias.isEmpty) =>
        const [''],
      _ => [for (final level in kEffortLevels) level.alias],
    };
    final effort =
        [
          _effort,
          model?.defaultEffort,
          kDefaultEffortAlias,
        ].where(efforts.contains).firstOrNull ??
        efforts.firstOrNull;
    final canSave =
        provider != null && model != null && effort != null && !_saving;

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(t.keelAiDefaults),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(t.keelAiDefaultsDescription),
              if (providerSnapshot.hasError)
                Text(t.messageErrorGeneric)
              else if (providers == null)
                const LinearProgressIndicator()
              else if (providers.isEmpty)
                Text(t.keelAiDefaultsNoProviders)
              else ...[
                _dropdown<AgentProvider>(
                  label: t.chatProvider,
                  value: provider,
                  options: {
                    for (final option in providers) option: option.label,
                  },
                  onChanged: _saving ? null : _selectProvider,
                ),
                if (modelSnapshot.hasError)
                  Text(t.messageErrorGeneric)
                else if (provider != null &&
                    modelSnapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator()
                else if (provider != null && model == null)
                  Text(t.keelAiDefaultsNoModels)
                else if (model != null) ...[
                  _dropdown<String>(
                    label: t.chatModel,
                    value: model.alias,
                    options: models.map(
                      (alias, option) => MapEntry(alias, option.label),
                    ),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _model = value),
                  ),
                  _dropdown<String>(
                    label: t.chatEffort,
                    value: effort,
                    options: {
                      for (final level in efforts)
                        level: level.isEmpty
                            ? t.keelAiDefaultsAutomatic
                            : effortLabel(level),
                    },
                    onChanged: _saving || efforts.length == 1
                        ? null
                        : (value) => setState(() => _effort = value),
                  ),
                ],
              ],
              if (_saveFailed) Text(t.messageErrorGeneric),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: Text(t.buttonCancel),
          ),
          FilledButton(
            onPressed: canSave
                ? () => _save((
                    provider: provider,
                    model: model.alias,
                    effort: effort,
                  ))
                : null,
            child: Text(t.buttonSave),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required Map<T, String> options,
    required ValueChanged<T?>? onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          isExpanded: true,
          menuMaxHeight: 360,
          items: [
            for (final option in options.entries)
              DropdownMenuItem(
                value: option.key,
                child: Text(option.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
