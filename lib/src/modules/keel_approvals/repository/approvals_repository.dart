/// `/v1/keel-bot/approvals`, with the person's session.
library;

import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_list_page.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_record.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';

class ApprovalsRepository {
  const ApprovalsRepository();

  /// keel-api's `status` for every approval, whatever its status.
  static const String allStatuses = 'all';

  KeelApiClient get _client => KeelApiService.client.notifier;

  /// The approvals in [status] (an [ApprovalStatus.wire] or [allStatuses]),
  /// newest first, at most [limit] (keel-api clamps it to 1–200).
  Future<Result<ApprovalListPage, KeelApiFailure>> list({
    required String status,
    required int limit,
  }) async => (await _client.getObject(
    KeelApiPaths.approvals,
    query: <String, Object?>{'status': status, 'limit': limit},
  )).map(ApprovalListPage.fromJson);

  /// Decides pending approval [id]: keel-api moves it to `deciding` and
  /// sends the decision to its node. `409` when it was no longer pending.
  Future<Result<ApprovalRecord, KeelApiFailure>> decide(
    String id, {
    required bool approve,
  }) async => (await _client.putObject(
    KeelApiPaths.approvalDecision(id),
    body: <String, Object?>{'decision': approve ? 'approve' : 'deny'},
  )).map(ApprovalRecord.fromJson);
}
