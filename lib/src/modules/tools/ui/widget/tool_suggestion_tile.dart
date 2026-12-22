import 'package:flutter/material.dart';

import 'package:keel_core/core/services/tool_execution_service.dart';
import 'package:keel_core/modules/tool_suggestions/model/tool_suggestion.dart';
import 'package:keel_core/modules/tools/model/tool.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/tools/ui/screen/tool_form_screen.dart';
import 'package:keel_ui/src/modules/tools/viewmodel/tool_suggestions_viewmodel.dart';

/// One suggestion: how often the work was done by hand, and open, the script,
/// what it prints and what can be done with it.
class ToolSuggestionTile extends StatelessWidget {
  const ToolSuggestionTile({super.key, required this.suggestion});

  final ToolSuggestion suggestion;

  Future<void> _create(BuildContext context) async {
    final created = await openToolFormScreen(
      context,
      draft: (
        name: suggestion.suggestedName,
        description: suggestion.suggestedDescription,
        runtime: ToolRuntime.bash,
        code: suggestion.script,
      ),
    );
    // Closing the form without registering decides nothing.
    if (created != true) return;
    await ToolSuggestionsService.instance.notifier.resolve(
      suggestion,
      accepted: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogRow(
      listKey: ToolSuggestionsViewModel.listKey,
      id: suggestion.signature,
      name: suggestion.suggestedName,
      tag: CatalogPill(
        label: switch (suggestion) {
          ToolSuggestion(coveredBy: final tool) when tool.isNotEmpty =>
            t.toolSuggestionCovered(tool),
          ToolSuggestion(readOnly: true) => t.toolSuggestionReads,
          _ => t.toolSuggestionWrites,
        },
      ),
      meta: TextSpan(
        text: t.toolSuggestionMeta(suggestion.calls, suggestion.sessions),
      ),
      actions: [
        CatalogTextAction(
          label: t.toolSuggestionCreate,
          primary: true,
          onPressed: () => _create(context),
        ),
        CatalogIconAction(
          icon: Icons.close,
          tooltip: t.tooltipDismiss,
          onPressed: () => ToolSuggestionsService.instance.notifier.resolve(
            suggestion,
            accepted: false,
          ),
        ),
      ],
      body: _SuggestionDetail(suggestion: suggestion),
    );
  }
}

class _SuggestionDetail extends StatefulWidget {
  const _SuggestionDetail({required this.suggestion});

  final ToolSuggestion suggestion;

  @override
  State<_SuggestionDetail> createState() => _SuggestionDetailState();
}

class _SuggestionDetailState extends State<_SuggestionDetail> {
  bool _running = false;
  ToolRunResult? _result;

  Future<void> _tryOut() async {
    setState(() => _running = true);
    final result = await ToolSuggestionsService.instance.notifier.tryOut(
      widget.suggestion,
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final suggestion = widget.suggestion;
    final project = ToolSuggestionsService.instance.notifier.trialProject;
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        CatalogDetailGrid(
          entries: [
            (t.toolSuggestionStepsLabel, CatalogChips(names: suggestion.steps)),
            (
              t.toolSuggestionCostLabel,
              CatalogDetailText(
                t.toolSuggestionCost(
                  suggestion.typedTokens,
                  suggestion.projects,
                ),
              ),
            ),
            (t.toolCodeLabel, CatalogCodeBlock(suggestion.script)),
            if (result != null)
              (
                t.toolSuggestionResultLabel,
                CatalogCodeBlock(
                  [result.stdout, result.stderr]
                      .map((text) => text.trim())
                      .where((e) => e.isNotEmpty)
                      .join('\n'),
                ),
              ),
          ],
        ),
        if (!suggestion.readOnly)
          CatalogDetailText(t.toolSuggestionNoTrial, soft: true)
        else if (project != null)
          Align(
            alignment: Alignment.centerLeft,
            child: CatalogTextAction(
              label: t.toolSuggestionTry(project.name),
              onPressed: _running ? null : _tryOut,
            ),
          ),
      ],
    );
  }
}
