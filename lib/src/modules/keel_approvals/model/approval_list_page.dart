import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_record.dart';

/// What `GET /v1/keel-bot/approvals` answers: the approvals asked for,
/// newest first, and how many are pending in all.
class ApprovalListPage {
  const ApprovalListPage({
    this.approvals = const <ApprovalRecord>[],
    this.pending = 0,
  });

  final List<ApprovalRecord> approvals;
  final int pending;

  ApprovalListPage copyWith({List<ApprovalRecord>? approvals, int? pending}) =>
      ApprovalListPage(
        approvals: approvals ?? this.approvals,
        pending: pending ?? this.pending,
      );

  factory ApprovalListPage.fromJson(Map<String, dynamic> json) =>
      ApprovalListPage(
        approvals: switch (json['approvals']) {
          final List<Object?> rows =>
            rows
                .whereType<Map<String, dynamic>>()
                .map(ApprovalRecord.fromJson)
                .toList(growable: false),
          _ => const <ApprovalRecord>[],
        },
        pending: KeelJson.decodeInt(json['pending']) ?? 0,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'approvals': approvals.map((approval) => approval.toJson()).toList(),
    'pending': pending,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApprovalListPage &&
          pending == other.pending &&
          approvals.length == other.approvals.length &&
          approvals.indexed.every(
            (entry) => entry.$2 == other.approvals[entry.$1],
          );

  @override
  int get hashCode => Object.hash(Object.hashAll(approvals), pending);
}
