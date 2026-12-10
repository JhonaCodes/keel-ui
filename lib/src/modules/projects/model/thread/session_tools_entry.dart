import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';

/// Una línea de la pestaña «Herramientas»: la cabeza de un grupo (internas,
/// skills, MCP, Keel) con sus totales, o una llamada del grupo. Plana para
/// que la lista se arme a demanda aunque la sesión tenga cientos.
///
/// Transitorio: no se serializa.
sealed class SessionToolsEntry {
  const SessionToolsEntry();
}

final class SessionToolsGroupHead extends SessionToolsEntry {
  const SessionToolsGroupHead({
    required this.category,
    required this.count,
    required this.totals,
  });

  final ThreadToolCategory category;
  final int count;
  final List<ThreadToolTotal> totals;

  SessionToolsGroupHead copyWith({
    ThreadToolCategory? category,
    int? count,
    List<ThreadToolTotal>? totals,
  }) => SessionToolsGroupHead(
    category: category ?? this.category,
    count: count ?? this.count,
    totals: totals ?? this.totals,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionToolsGroupHead &&
          category == other.category &&
          count == other.count &&
          CollectionEquality.list(totals, other.totals);

  @override
  int get hashCode => Object.hash(category, count, Object.hashAll(totals));
}

final class SessionToolsCall extends SessionToolsEntry {
  const SessionToolsCall(this.row);

  final ThreadToolRow row;

  SessionToolsCall copyWith({ThreadToolRow? row}) =>
      SessionToolsCall(row ?? this.row);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SessionToolsCall && row == other.row;

  @override
  int get hashCode => row.hashCode;
}
