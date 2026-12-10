import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_category.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_detail.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';

/// An approval as keel-api answers it (`ApprovalView`): something a node
/// asked the owner to approve, and how it ended.
class ApprovalRecord {
  const ApprovalRecord({
    required this.id,
    required this.nodeId,
    required this.source,
    required this.kind,
    required this.title,
    required this.createdAt,
    this.externalId = '',
    this.detail = const ApprovalDetail(),
    this.status = ApprovalStatus.pending,
    this.decision,
    this.decidedBy,
    this.message,
    this.decidedAt,
    this.resolvedAt,
    this.sessionId,
  });

  final String id;

  /// The node that asked, and the one that applies the decision.
  final String nodeId;
  final String source;
  final String kind;

  /// The item's id on the node.
  final String externalId;
  final String title;
  final ApprovalDetail detail;
  final ApprovalStatus status;

  /// `approve` or `deny`, once the owner decided.
  final String? decision;

  /// The username of the person who decided.
  final String? decidedBy;

  /// What the node reported when it applied the decision.
  final String? message;
  final DateTime createdAt;
  final DateTime? decidedAt;
  final DateTime? resolvedAt;

  /// The node's session it belongs to, for a `session.*` kind.
  final String? sessionId;

  ApprovalCategory get category =>
      ApprovalCategory.of(source: source, kind: kind);

  ApprovalRecord copyWith({
    String? id,
    String? nodeId,
    String? source,
    String? kind,
    String? externalId,
    String? title,
    ApprovalDetail? detail,
    ApprovalStatus? status,
    String? decision,
    String? decidedBy,
    String? message,
    DateTime? createdAt,
    DateTime? decidedAt,
    DateTime? resolvedAt,
    String? sessionId,
  }) => ApprovalRecord(
    id: id ?? this.id,
    nodeId: nodeId ?? this.nodeId,
    source: source ?? this.source,
    kind: kind ?? this.kind,
    externalId: externalId ?? this.externalId,
    title: title ?? this.title,
    detail: detail ?? this.detail,
    status: status ?? this.status,
    decision: decision ?? this.decision,
    decidedBy: decidedBy ?? this.decidedBy,
    message: message ?? this.message,
    createdAt: createdAt ?? this.createdAt,
    decidedAt: decidedAt ?? this.decidedAt,
    resolvedAt: resolvedAt ?? this.resolvedAt,
    sessionId: sessionId ?? this.sessionId,
  );

  factory ApprovalRecord.fromJson(Map<String, dynamic> json) => ApprovalRecord(
    id: KeelJson.decodeText(json['id']) ?? '',
    nodeId: KeelJson.decodeText(json['node_id']) ?? '',
    source: KeelJson.decodeText(json['source']) ?? '',
    kind: KeelJson.decodeText(json['kind']) ?? '',
    externalId: KeelJson.decodeText(json['external_id']) ?? '',
    title: KeelJson.decodeText(json['title']) ?? '',
    detail: switch (json['detail']) {
      final Map<String, dynamic> detail => ApprovalDetail.fromJson(detail),
      _ => const ApprovalDetail(),
    },
    status: ApprovalStatus.fromWire(json['status']),
    decision: KeelJson.decodeText(json['decision']),
    decidedBy: KeelJson.decodeText(json['decided_by']),
    message: KeelJson.decodeText(json['message']),
    createdAt:
        KeelJson.decodeTimestamp(json['created_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    decidedAt: KeelJson.decodeTimestamp(json['decided_at']),
    resolvedAt: KeelJson.decodeTimestamp(json['resolved_at']),
    sessionId: KeelJson.decodeText(json['session_id']),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'node_id': nodeId,
    'source': source,
    'kind': kind,
    'external_id': externalId,
    'title': title,
    'detail': detail.toJson(),
    'status': status.wire,
    'decision': decision,
    'decided_by': decidedBy,
    'message': message,
    'created_at': createdAt.toUtc().toIso8601String(),
    'decided_at': decidedAt?.toUtc().toIso8601String(),
    'resolved_at': resolvedAt?.toUtc().toIso8601String(),
    'session_id': sessionId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApprovalRecord &&
          id == other.id &&
          nodeId == other.nodeId &&
          source == other.source &&
          kind == other.kind &&
          externalId == other.externalId &&
          title == other.title &&
          detail == other.detail &&
          status == other.status &&
          decision == other.decision &&
          decidedBy == other.decidedBy &&
          message == other.message &&
          createdAt == other.createdAt &&
          decidedAt == other.decidedAt &&
          resolvedAt == other.resolvedAt &&
          sessionId == other.sessionId;

  @override
  int get hashCode => Object.hash(
    id,
    nodeId,
    source,
    kind,
    externalId,
    title,
    detail,
    status,
    decision,
    decidedBy,
    message,
    createdAt,
    decidedAt,
    resolvedAt,
    sessionId,
  );
}
