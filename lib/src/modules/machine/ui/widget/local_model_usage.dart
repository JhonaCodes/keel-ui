import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:keel_core/integrations/llm/llm.dart';
import 'package:keel_core/integrations/usage_ledger/usage_ledger_data.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/integrations/usage_ledger/usage_ledger.dart';

/// A model loaded in the local Ollama server, as `/api/ps` reports it, with
/// the context the last Keel turn on it took.
class LocalLoadedModel {
  const LocalLoadedModel({
    required this.name,
    required this.contextWindow,
    required this.contextUsed,
  });

  final String name;

  /// The context Ollama allocated for the model (`context_length`).
  final int contextWindow;

  /// Tokens the last Keel turn on this model filled. 0: no turn yet.
  final int contextUsed;

  double get ratio =>
      contextWindow <= 0 ? 0 : (contextUsed / contextWindow).clamp(0.0, 1.0);
}

/// Reads and unloads the models of the local Ollama server. Loopback only.
abstract final class LocalModelServer {
  static Uri _api(String path) => Uri.parse(kOllamaBaseUrl).resolve(path);

  /// The loaded models, or null when Ollama does not answer.
  static Future<List<LocalLoadedModel>?> loaded() async {
    try {
      final response = await http
          .get(_api('/api/ps'))
          .timeout(const Duration(seconds: 3));
      if (response.statusCode >= 400) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final entries = UsageLedgerService.instance.notifier.data.entries;
      return [
        for (final model
            in (decoded['models'] as List? ?? const []).whereType<Map>())
          if (model['name'] case final String name when name.isNotEmpty)
            LocalLoadedModel(
              name: name,
              contextWindow: (model['context_length'] as num?)?.toInt() ?? 0,
              contextUsed: _lastContext(entries, name),
            ),
      ];
    } catch (_) {
      return null;
    }
  }

  static int _lastContext(List<UsageEntry> entries, String model) {
    for (final entry in entries.reversed) {
      if (entry.provider == AgentProvider.ollama.alias &&
          entry.model == model) {
        final used = entry.contextUsedTokens;
        return used > 0 ? used : entry.inputTokens + entry.outputTokens;
      }
    }
    return 0;
  }

  /// Unloads [model]: Ollama drops it from memory, and its context with it.
  static Future<bool> unload(String model) async {
    try {
      final response = await http
          .post(
            _api('/api/generate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'model': model, 'keep_alive': 0}),
          )
          .timeout(const Duration(seconds: 15));
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }
}

/// The local Ollama models in the usage block: one line per loaded model with
/// its context bar and a button that clears it. Nothing when Ollama is not
/// running or has nothing loaded.
class LocalModelUsage extends StatefulWidget {
  const LocalModelUsage({super.key, required this.gap});

  /// The space above the block. It is drawn here, and not by the column that
  /// holds it, so that with nothing loaded there is no space either.
  final double gap;

  @override
  State<LocalModelUsage> createState() => _LocalModelUsageState();
}

class _LocalModelUsageState extends State<LocalModelUsage> {
  static const _every = Duration(seconds: 10);

  List<LocalLoadedModel> _models = const [];
  final Set<String> _clearing = {};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    _timer = Timer.periodic(_every, (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final models = await LocalModelServer.loaded();
    if (!mounted) return;
    setState(() => _models = models ?? const []);
  }

  Future<void> _clear(String model) async {
    setState(() => _clearing.add(model));
    await LocalModelServer.unload(model);
    if (!mounted) return;
    _clearing.remove(model);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_models.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: widget.gap),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 5,
        children: [
          for (final model in _models)
            _LocalModelLine(
              model: model,
              clearing: _clearing.contains(model.name),
              onClear: () => _clear(model.name),
            ),
        ],
      ),
    );
  }
}

class _LocalModelLine extends StatelessWidget {
  const _LocalModelLine({
    required this.model,
    required this.clearing,
    required this.onClear,
  });

  final LocalLoadedModel model;
  final bool clearing;
  final VoidCallback onClear;

  static String _tokens(int value) =>
      value >= 1000 ? '${(value / 1000).toStringAsFixed(1)}k' : '$value';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: 11.5,
      color: scheme.onSurfaceVariant,
    );
    final percent = (model.ratio * 100).round();
    final barColor = model.ratio >= 0.9
        ? scheme.error
        : model.ratio >= 0.7
        ? scheme.primary
        : scheme.tertiary;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 4,
      children: [
        Row(
          spacing: 7,
          children: [
            Container(
              width: 16,
              height: 16,
              alignment: .center,
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'O',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 9.5,
                  fontWeight: .w700,
                  color: scheme.onSecondary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                'Ollama · ${model.name}',
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  color: scheme.onSurface,
                ),
              ),
            ),
            Tooltip(
              message: t.usageLocalClearTooltip,
              child: TextButton(
                onPressed: clearing ? null : onClear,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: .shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  t.usageLocalClear,
                  style: style?.copyWith(color: scheme.primary),
                ),
              ),
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            SizedBox(width: 52, child: Text(t.usageLocalContext, style: style)),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: model.ratio,
                  minHeight: 5,
                  backgroundColor: scheme.outlineVariant,
                  color: barColor,
                ),
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '$percent%',
                textAlign: .right,
                style: style?.copyWith(
                  fontWeight: .w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 60),
          child: Text(
            '${_tokens(model.contextUsed)} / ${_tokens(model.contextWindow)} '
            'tokens',
            style: style?.copyWith(fontSize: 11),
          ),
        ),
      ],
    );
  }
}
