import 'package:keel_ui/src/modules/keel_approvals/model/approval_category.dart';

/// The chips over the list of pending approvals.
enum ApprovalFilter {
  /// Every pending approval.
  pending,
  permissions,
  steps,
  gpt;

  /// Whether an approval of [category] shows under this filter.
  bool keeps(ApprovalCategory category) => switch (this) {
    ApprovalFilter.pending => true,
    ApprovalFilter.permissions => category == ApprovalCategory.permission,
    ApprovalFilter.steps => category == ApprovalCategory.step,
    ApprovalFilter.gpt => category == ApprovalCategory.gpt,
  };
}
