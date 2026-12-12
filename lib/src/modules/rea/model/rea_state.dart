import 'package:flutter/foundation.dart';

import 'package:keel_core/integrations/rea/rea.dart' show ReaToolInfo;

/// Un nodo del workflow `rea`, tal como se muestra en el flujo.
@immutable
class ReaFlowNode {
  const ReaFlowNode({
    required this.id,
    required this.title,
    this.dependsOn = const [],
    this.usesRea = false,
  });

  final String id;
  final String title;

  /// Los títulos de los nodos de los que depende.
  final List<String> dependsOn;

  /// Si el paso recibe el servidor `keel-rea`.
  final bool usesRea;

  ReaFlowNode copyWith({
    String? title,
    List<String>? dependsOn,
    bool? usesRea,
  }) => ReaFlowNode(
    id: id,
    title: title ?? this.title,
    dependsOn: dependsOn ?? this.dependsOn,
    usesRea: usesRea ?? this.usesRea,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'dependsOn': dependsOn,
    'usesRea': usesRea,
  };

  factory ReaFlowNode.fromJson(Map<String, dynamic> json) => ReaFlowNode(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    dependsOn: (json['dependsOn'] as List?)?.cast<String>() ?? const [],
    usesRea: json['usesRea'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is ReaFlowNode &&
      other.id == id &&
      other.title == title &&
      listEquals(other.dependsOn, dependsOn) &&
      other.usesRea == usesRea;

  @override
  int get hashCode =>
      Object.hash(id, title, Object.hashAll(dependsOn), usesRea);
}

/// Lo que muestra la sección «Rea»: las tools, el flujo y el estado.
@immutable
class ReaState {
  const ReaState({
    this.tools = const [],
    this.serverRunning = false,
    this.workflowSeeded = false,
    this.workflowNodes = const [],
  });

  final List<ReaToolInfo> tools;
  final bool serverRunning;
  final bool workflowSeeded;
  final List<ReaFlowNode> workflowNodes;

  ReaState copyWith({
    List<ReaToolInfo>? tools,
    bool? serverRunning,
    bool? workflowSeeded,
    List<ReaFlowNode>? workflowNodes,
  }) => ReaState(
    tools: tools ?? this.tools,
    serverRunning: serverRunning ?? this.serverRunning,
    workflowSeeded: workflowSeeded ?? this.workflowSeeded,
    workflowNodes: workflowNodes ?? this.workflowNodes,
  );

  /// Las tools vienen del catálogo compilado de keel_core: no se persisten,
  /// así que solo viaja el estado.
  Map<String, Object?> toJson() => {
    'serverRunning': serverRunning,
    'workflowSeeded': workflowSeeded,
    'workflowNodes': [for (final node in workflowNodes) node.toJson()],
  };

  factory ReaState.fromJson(Map<String, dynamic> json) => ReaState(
    serverRunning: json['serverRunning'] as bool? ?? false,
    workflowSeeded: json['workflowSeeded'] as bool? ?? false,
    workflowNodes: [
      for (final raw in (json['workflowNodes'] as List?) ?? const [])
        if (raw is Map) ReaFlowNode.fromJson(raw.cast<String, dynamic>()),
    ],
  );

  @override
  bool operator ==(Object other) =>
      other is ReaState &&
      listEquals(other.tools, tools) &&
      other.serverRunning == serverRunning &&
      other.workflowSeeded == workflowSeeded &&
      listEquals(other.workflowNodes, workflowNodes);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(tools),
    serverRunning,
    workflowSeeded,
    Object.hashAll(workflowNodes),
  );
}
