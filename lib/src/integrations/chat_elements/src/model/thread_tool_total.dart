import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';

/// Cuántas llamadas hubo de una cosa: «Bash 7», «rea 2», «keel ·
/// check_roadmap_format 1».
///
/// [key] es el nombre de la herramienta interna, la skill, el servidor MCP o
/// la tool de Keel, según [category]. Transitorio: no se serializa.
class ThreadToolTotal {
  const ThreadToolTotal({
    required this.category,
    required this.key,
    required this.count,
  });

  final ThreadToolCategory category;
  final String key;
  final int count;

  ThreadToolTotal copyWith({
    ThreadToolCategory? category,
    String? key,
    int? count,
  }) => ThreadToolTotal(
    category: category ?? this.category,
    key: key ?? this.key,
    count: count ?? this.count,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadToolTotal &&
          category == other.category &&
          key == other.key &&
          count == other.count;

  @override
  int get hashCode => Object.hash(category, key, count);
}
