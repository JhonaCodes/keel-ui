import 'package:keel_ui/src/modules/keel_approvals/model/approval_category.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';

/// An approval that is no longer waiting, as «Historial» lists it: what it
/// was, on which machine, how it ended, who decided and when.
///
/// Transient state of the screen, built from keel-api's list: it carries no
/// `toJson` / `fromJson`.
class ApprovalHistoryEntry {
  const ApprovalHistoryEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.machine,
    required this.status,
    required this.createdAt,
    this.decidedBy = '',
    this.endedAt,
    this.message = '',
  });

  final String id;
  final ApprovalCategory category;
  final String title;
  final String machine;
  final ApprovalStatus status;
  final DateTime createdAt;

  /// The username that decided; empty when it was answered on the node.
  final String decidedBy;

  /// When it was decided or, failing that, when it ended.
  final DateTime? endedAt;

  /// What the node reported.
  final String message;

  ApprovalHistoryEntry copyWith({
    String? id,
    ApprovalCategory? category,
    String? title,
    String? machine,
    ApprovalStatus? status,
    DateTime? createdAt,
    String? decidedBy,
    DateTime? endedAt,
    String? message,
  }) => ApprovalHistoryEntry(
    id: id ?? this.id,
    category: category ?? this.category,
    title: title ?? this.title,
    machine: machine ?? this.machine,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    decidedBy: decidedBy ?? this.decidedBy,
    endedAt: endedAt ?? this.endedAt,
    message: message ?? this.message,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApprovalHistoryEntry &&
          id == other.id &&
          category == other.category &&
          title == other.title &&
          machine == other.machine &&
          status == other.status &&
          createdAt == other.createdAt &&
          decidedBy == other.decidedBy &&
          endedAt == other.endedAt &&
          message == other.message;

  @override
  int get hashCode => Object.hash(
    id,
    category,
    title,
    machine,
    status,
    createdAt,
    decidedBy,
    endedAt,
    message,
  );
}
