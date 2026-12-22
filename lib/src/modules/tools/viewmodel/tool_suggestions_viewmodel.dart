import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/tool_execution_service.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/modules/tool_suggestions/model/tool_suggestion.dart';
import 'package:keel_core/modules/tool_suggestions/service/tool_suggestions_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';

/// The tools Keel proposes for the work agents repeat by hand.
class ToolSuggestionsViewModel
    extends StoreMirrorViewModel<ToolSuggestionsState> {
  ToolSuggestionsViewModel() : super(ToolSuggestionsStore.instance);

  /// The key of the list in `CatalogListService`.
  static const listKey = 'tool-suggestions';

  Future<void> scan() => ToolSuggestionsStore.instance.scan();

  /// The project whose folder a draft is tried in: the one on screen.
  Project? get trialProject =>
      ProjectsStore.instance.data.selectedProject ??
      ProjectsStore.instance.data.projects.firstOrNull;

  Future<ToolRunResult?> tryOut(ToolSuggestion suggestion) async =>
      switch (trialProject) {
        final project? => ToolSuggestionsStore.instance.tryOut(
          suggestion,
          workingDirectory: project.workingDirectory,
        ),
        _ => null,
      };

  Future<void> resolve(ToolSuggestion suggestion, {required bool accepted}) =>
      ToolSuggestionsStore.instance.resolve(suggestion, accepted: accepted);
}

mixin ToolSuggestionsService {
  static final ReactiveNotifier<ToolSuggestionsViewModel> instance =
      ReactiveNotifier<ToolSuggestionsViewModel>(
        () => ToolSuggestionsViewModel(),
      );
}
