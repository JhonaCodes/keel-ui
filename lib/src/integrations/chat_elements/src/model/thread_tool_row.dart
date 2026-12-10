import 'package:keel_core/modules/agents/model/message_block.dart';

/// En qué grupo cuenta una llamada: las herramientas propias del CLI, las
/// skills, las MCP de afuera (por servidor) y las tools de Keel.
enum ThreadToolCategory { internal, skill, mcp, keel }

/// Una fila de herramienta del hilo: la llamada guardada, clasificada.
///
/// Transitorio: lo arma el ViewModel del hilo en cada lectura y no se
/// serializa (la llamada misma se guarda como [MessageToolBlock]).
class ThreadToolRow {
  const ThreadToolRow({
    required this.call,
    required this.category,
    this.isTestRun = false,
  });

  final MessageToolBlock call;
  final ThreadToolCategory category;

  /// Un `Bash` cuyo comando corre tests (`flutter test`, `yarn test`,
  /// `cargo test`, `pytest`…): va al grafo de impacto.
  final bool isTestRun;

  ThreadToolRow copyWith({
    MessageToolBlock? call,
    ThreadToolCategory? category,
    bool? isTestRun,
  }) => ThreadToolRow(
    call: call ?? this.call,
    category: category ?? this.category,
    isTestRun: isTestRun ?? this.isTestRun,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadToolRow &&
          call == other.call &&
          category == other.category &&
          isTestRun == other.isTestRun;

  @override
  int get hashCode => Object.hash(call, category, isTestRun);
}
