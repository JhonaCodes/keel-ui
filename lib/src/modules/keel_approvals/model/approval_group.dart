import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';

/// The pending approvals of one machine, under its name.
///
/// Transient state of the screen: no `toJson` / `fromJson`.
class ApprovalGroup {
  const ApprovalGroup({
    required this.machine,
    required this.approvals,
    this.isLocal = false,
  });

  final String machine;
  final List<PendingApproval> approvals;

  /// This machine's: listed first, answered here.
  final bool isLocal;

  ApprovalGroup copyWith({
    String? machine,
    List<PendingApproval>? approvals,
    bool? isLocal,
  }) => ApprovalGroup(
    machine: machine ?? this.machine,
    approvals: approvals ?? this.approvals,
    isLocal: isLocal ?? this.isLocal,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApprovalGroup &&
          machine == other.machine &&
          isLocal == other.isLocal &&
          approvals.length == other.approvals.length &&
          approvals.indexed.every(
            (entry) => entry.$2 == other.approvals[entry.$1],
          );

  @override
  int get hashCode => Object.hash(machine, isLocal, Object.hashAll(approvals));
}
