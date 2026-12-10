import 'package:keel_core/modules/projects/model/session_subagent.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_run.dart';

/// Un subagente como rama del paso que lo abrió: en el color (aclarado) de
/// su padre, si corrió a la par de otro, cuánto tardó, sus herramientas y si
/// su respuesta es más larga de lo que se ve plegada.
///
/// Transitorio: lo arma el ViewModel del hilo y no se serializa.
class ThreadSubagentView {
  const ThreadSubagentView({
    required this.subagent,
    required this.parentPaletteIndex,
    required this.durationMs,
    required this.tools,
    this.isParallel = false,
    this.hasLongResult = false,
  });

  final SessionSubagent subagent;

  /// La ranura de la paleta del agente que lo abrió.
  final int parentPaletteIndex;
  final int durationMs;

  /// Sus herramientas, plegadas del todo: se abren con su línea.
  final ThreadToolRun tools;

  /// Corrió a la vez que otro subagente del mismo paso.
  final bool isParallel;

  /// La respuesta no entra en las líneas que se ven plegadas.
  final bool hasLongResult;

  /// Hay algo para abrir: sus herramientas o el resto de la respuesta.
  bool get canUnfold => tools.rows.isNotEmpty || hasLongResult;

  ThreadSubagentView copyWith({
    SessionSubagent? subagent,
    int? parentPaletteIndex,
    int? durationMs,
    ThreadToolRun? tools,
    bool? isParallel,
    bool? hasLongResult,
  }) => ThreadSubagentView(
    subagent: subagent ?? this.subagent,
    parentPaletteIndex: parentPaletteIndex ?? this.parentPaletteIndex,
    durationMs: durationMs ?? this.durationMs,
    tools: tools ?? this.tools,
    isParallel: isParallel ?? this.isParallel,
    hasLongResult: hasLongResult ?? this.hasLongResult,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadSubagentView &&
          subagent == other.subagent &&
          parentPaletteIndex == other.parentPaletteIndex &&
          durationMs == other.durationMs &&
          tools == other.tools &&
          isParallel == other.isParallel &&
          hasLongResult == other.hasLongResult;

  @override
  int get hashCode => Object.hash(
    subagent,
    parentPaletteIndex,
    durationMs,
    tools,
    isParallel,
    hasLongResult,
  );
}
