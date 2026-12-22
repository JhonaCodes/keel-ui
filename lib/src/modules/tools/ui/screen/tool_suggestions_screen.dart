import 'dart:async';

import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/tool_suggestions/model/tool_suggestion.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/tools/ui/widget/tool_suggestion_tile.dart';
import 'package:keel_ui/src/modules/tools/viewmodel/tool_suggestions_viewmodel.dart';

Future<void> openToolSuggestionsScreen(BuildContext context) =>
    showFormPanel<void>(
      context,
      width: 720,
      child: const ToolSuggestionsScreen(),
    );

/// The work agents repeat by hand, each with the script that would do it. It
/// looks at the threads when it opens; nothing is created from here without
/// going through the form.
class ToolSuggestionsScreen extends StatefulWidget {
  const ToolSuggestionsScreen({super.key});

  @override
  State<ToolSuggestionsScreen> createState() => _ToolSuggestionsScreenState();
}

class _ToolSuggestionsScreenState extends State<ToolSuggestionsScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(ToolSuggestionsService.instance.notifier.scan());
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text(
          t.toolSuggestionsTitle,
          style: const TextStyle(fontSize: 16, fontWeight: .w600),
        ),
        shape: const Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      body:
          ReactiveViewModelBuilder<
            ToolSuggestionsViewModel,
            ToolSuggestionsState
          >(
            viewmodel: ToolSuggestionsService.instance.notifier,
            build: (state, viewmodel, keep) => switch (state) {
              ToolSuggestionsState(scanned: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              ToolSuggestionsState(suggestions: []) => CatalogEmpty(
                title: t.toolSuggestionsEmptyTitle,
                body: t.toolSuggestionsEmptyBody,
              ),
              _ => CatalogListBody(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                    child: CatalogDetailText(
                      t.toolSuggestionsIntro,
                      soft: true,
                    ),
                  ),
                  for (final suggestion in state.suggestions)
                    ToolSuggestionTile(
                      key: ValueKey(suggestion.signature),
                      suggestion: suggestion,
                    ),
                ],
              ),
            },
          ),
    );
  }
}
