import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_action.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_node.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_nodes_state.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';

class _Person implements AccessTokenSource {
  @override
  Future<String?> accessToken() async => 'kat_test';
  @override
  Future<String?> renew() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final action in [ApprovalAction.approve, ApprovalAction.deny]) {
    test(
      'a late poll cannot reopen a remote ${action.name} decision',
      () async {
        final started = Completer<void>();
        final release = Completer<void>();
        const row = {
          'id': 'a1',
          'node_id': 'other',
          'title': 'Test',
          'kind': 'session.permission',
          'source': 'session',
          'status': 'pending',
          'created_at': '2026-12-14T01:00:00Z',
        };
        final accepted = {
          ...row,
          'status': 'deciding',
          'decision': action.name,
        };
        var delay = false;
        var applied = false;
        final outcome = action.approves
            ? ApprovalStatus.approved
            : ApprovalStatus.denied;
        final api = KeelApiService.client.notifier;
        api
          ..useHttpClient(
            MockClient((request) async {
              if (request.method == 'PUT') {
                expect(request.url.path, '/v1/keel-bot/approvals/a1/decision');
                expect(jsonDecode(request.body), {'decision': action.name});
                return http.Response(jsonEncode(accepted), 200);
              }
              expect(request.url.path, '/v1/keel-bot/approvals');
              if (applied) {
                final history = request.url.queryParameters['status'] == 'all';
                return http.Response(
                  jsonEncode({
                    'approvals': [
                      if (history) {...accepted, 'status': outcome.wire},
                    ],
                    'pending': 0,
                  }),
                  200,
                );
              }
              final pending =
                  request.url.queryParameters['status'] == 'pending';
              // Approve while the pending list is in flight, deny while
              // the second request (history) is still in flight.
              if (delay && pending == action.approves && !started.isCompleted) {
                started.complete();
                await release.future;
              }
              return http.Response(
                jsonEncode({
                  'approvals': [row],
                  'pending': 1,
                }),
                200,
              );
            }),
          )
          ..point('https://api.example.com', tokens: _Person());
        final account = KeelAccountService.instance.notifier;
        final nodes = KeelNodesService.instance.notifier;
        account.updateSilently(
          const KeelAccountState(status: KeelAccountStatus.signedIn),
        );
        nodes.updateSilently(
          const KeelNodesState(
            nodes: [
              KeelNode(
                id: 'other',
                kind: KeelNode.serverKind,
                label: 'Other',
                online: true,
              ),
            ],
          ),
        );
        final approvals = ApprovalsService.instance.notifier;
        await pumpEventQueue();
        addTearDown(() {
          if (!release.isCompleted) release.complete();
          account.updateState(const KeelAccountState());
          api.detach();
          nodes.clear();
        });
        await approvals.refresh();
        final card = approvals.data.pending.singleWhere(
          (p) => p.remoteId == 'a1',
        );
        delay = true;
        final stalePoll = approvals.refresh();
        await started.future.timeout(const Duration(seconds: 3));
        await approvals.decide(card, action);
        expect(approvals.data.history.single.status, ApprovalStatus.deciding);
        expect(
          approvals.data.pending.where((p) => p.remoteId == 'a1'),
          isEmpty,
        );
        release.complete();
        await stalePoll;
        expect(
          approvals.data.pending.where((p) => p.remoteId == 'a1'),
          isEmpty,
        );
        expect(approvals.data.history.single.status, ApprovalStatus.deciding);
        expect(approvals.data.loading, isFalse);
        applied = true;
        await approvals.refresh();
        expect(approvals.data.history.single.status, outcome);
        expect(
          approvals.data.pending.where((p) => p.remoteId == 'a1'),
          isEmpty,
        );
      },
    );
  }
}
