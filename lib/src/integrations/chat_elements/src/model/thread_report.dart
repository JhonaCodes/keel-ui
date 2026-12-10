/// Los datos que dibujan los widgets de reporte del hilo de una sesión:
/// cambios de archivos, impacto, uso por agente y veredicto. Transitorios:
/// los arma el ViewModel del hilo en cada lectura y no se guardan.
library;

import 'package:keel_core/shared/collection_equality.dart';

/// Un archivo que cambió en un paso: su contenido antes (null si es nuevo)
/// y después, con las líneas sumadas y quitadas ya contadas.
class ThreadFileChange {
  const ThreadFileChange({
    required this.path,
    required this.after,
    required this.added,
    required this.removed,
    this.before,
  });

  final String path;
  final String? before;
  final String after;
  final int added;
  final int removed;

  bool get isNew => before == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadFileChange &&
          path == other.path &&
          before == other.before &&
          after == other.after &&
          added == other.added &&
          removed == other.removed;

  @override
  int get hashCode => Object.hash(path, before, after, added, removed);
}

/// Qué es cada nodo del grafo de impacto.
enum ImpactNodeKind {
  /// Un archivo que el paso cambió.
  changed,

  /// Un archivo que el paso leyó o buscó y no cambió: lo usa o lo rodea.
  uses,

  /// «+N archivos más»: los que lo usan y no entran en el grafo.
  moreUses,

  /// Una corrida de tests que pasó.
  testPass,

  /// Una corrida de tests que falló.
  testFail,
}

class ImpactNode {
  const ImpactNode({
    required this.id,
    required this.label,
    required this.kind,
    this.detail = '',
    this.hiddenCount = 0,
  });

  final String id;

  /// El nombre corto (archivo o comando de test).
  final String label;

  /// La segunda línea: «+49 −1», «lo leyó», «1627 pasan», «2 fallan».
  final String detail;
  final ImpactNodeKind kind;

  /// En un [ImpactNodeKind.moreUses], cuántos archivos quedaron afuera.
  final int hiddenCount;

  ImpactNode copyWith({
    String? id,
    String? label,
    ImpactNodeKind? kind,
    String? detail,
    int? hiddenCount,
  }) => ImpactNode(
    id: id ?? this.id,
    label: label ?? this.label,
    kind: kind ?? this.kind,
    detail: detail ?? this.detail,
    hiddenCount: hiddenCount ?? this.hiddenCount,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImpactNode &&
          id == other.id &&
          label == other.label &&
          detail == other.detail &&
          kind == other.kind &&
          hiddenCount == other.hiddenCount;

  @override
  int get hashCode => Object.hash(id, label, detail, kind, hiddenCount);
}

class ImpactEdge {
  const ImpactEdge({
    required this.from,
    required this.to,
    this.failing = false,
  });

  final String from;
  final String to;

  /// Por acá llega una falla: se dibuja en rojo y punteada.
  final bool failing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImpactEdge &&
          from == other.from &&
          to == other.to &&
          failing == other.failing;

  @override
  int get hashCode => Object.hash(from, to, failing);
}

/// Del archivo cambiado a quien lo usa y a los tests, armado con lo que el
/// paso editó, leyó y corrió.
class ImpactGraph {
  const ImpactGraph({this.nodes = const [], this.edges = const []});

  final List<ImpactNode> nodes;
  final List<ImpactEdge> edges;

  bool get isEmpty => nodes.isEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImpactGraph &&
          CollectionEquality.list(nodes, other.nodes) &&
          CollectionEquality.list(edges, other.edges);

  @override
  int get hashCode => Object.hash(Object.hashAll(nodes), Object.hashAll(edges));
}

/// Una fila de «Uso de la sesión»: un agente (o los subagentes juntos).
class AgentUsageRow {
  const AgentUsageRow({
    required this.label,
    required this.share,
    required this.durationMs,
    required this.tokens,
    this.profileId = '',
    this.paletteIndex = 0,
    this.isSubagents = false,
  });

  final String profileId;
  final String label;

  /// 0..1 del total de la sesión.
  final double share;
  final int durationMs;
  final int tokens;
  final int paletteIndex;
  final bool isSubagents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AgentUsageRow &&
          profileId == other.profileId &&
          label == other.label &&
          share == other.share &&
          durationMs == other.durationMs &&
          tokens == other.tokens &&
          paletteIndex == other.paletteIndex &&
          isSubagents == other.isSubagents;

  @override
  int get hashCode => Object.hash(
    profileId,
    label,
    share,
    durationMs,
    tokens,
    paletteIndex,
    isSubagents,
  );
}

enum VerdictCheckState { ok, failed, pending }

class VerdictCheck {
  const VerdictCheck({required this.label, required this.state});

  final String label;
  final VerdictCheckState state;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerdictCheck && label == other.label && state == other.state;

  @override
  int get hashCode => Object.hash(label, state);
}

/// El GO / NO-GO de un paso como evento: quién, cuándo, qué se cumplió y qué
/// no, y el siguiente paso.
class StepVerdict {
  const StepVerdict({
    required this.go,
    required this.title,
    required this.authorName,
    required this.at,
    this.summary = '',
    this.checks = const [],
  });

  final bool go;
  final String title;
  final String authorName;
  final DateTime at;
  final String summary;
  final List<VerdictCheck> checks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StepVerdict &&
          go == other.go &&
          title == other.title &&
          authorName == other.authorName &&
          at == other.at &&
          summary == other.summary &&
          CollectionEquality.list(checks, other.checks);

  @override
  int get hashCode =>
      Object.hash(go, title, authorName, at, summary, Object.hashAll(checks));
}
