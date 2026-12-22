import 'package:keel_core/modules/memory/model/project_memory.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';

/// The name of a kind of memory, as the list, its filters and the form show it.
String memoryKindLabel(MemoryKind kind, AppLocalizations t) => switch (kind) {
  MemoryKind.decision => t.memoryKindDecision,
  MemoryKind.preference => t.memoryKindPreference,
  MemoryKind.reference => t.memoryKindReference,
  MemoryKind.fact => t.memoryKindFact,
};
