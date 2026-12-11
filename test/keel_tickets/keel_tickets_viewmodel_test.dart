import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_remote/model/desktop_node_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_node.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_nodes_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';
import 'package:keel_ui/src/modules/keel_tickets/viewmodel/keel_tickets_viewmodel.dart';

/// The person's session, as the account view model hands it to the client.
class _PersonSession implements AccessTokenSource {
  @override
  Future<String?> accessToken() async => 'kat_person';

  @override
  Future<String?> renew() async => null;
}

const _origin = 'https://api.example.com';

Map<String, Object?> _ticket(
  String id, {
  required String project,
  String status = 'discovered',
  Map<String, Object?>? task,
}) => <String, Object?>{
  'id': id,
  'ticket_id': 'AM-$id',
  'title': 'Ticket $id',
  'project': project,
  'status': status,
  'source': 'app',
  'source_name': 'Keel',
  'description': null,
  'description_enriched': 'What to do in $id',
  'created_at': '2026-12-10 18:42:00',
  'external_updated_at': null,
  'task': task,
};

void main() {
  late List<http.Request> sent;
  late http.Response Function(http.Request request) answer;

  void signIn() {
    KeelApiService.client.notifier
      ..useHttpClient(
        MockClient((request) async {
          sent.add(request);
          return answer(request);
        }),
      )
      ..point(_origin, tokens: _PersonSession());
    KeelAccountService.instance.notifier.updateState(
      const KeelAccountState(
        status: KeelAccountStatus.signedIn,
        origin: _origin,
      ),
    );
  }

  void nodeOn() => DesktopNodeService.instance.notifier.updateState(
    const DesktopNodeState(
      status: DesktopNodeStatus.on,
      nodeId: 'mac-desktop',
    ),
  );

  void serverOnline() => KeelNodesService.instance.notifier.updateState(
    const KeelNodesState(
      nodes: [
        KeelNode(
          id: 'hp-server',
          kind: KeelNode.serverKind,
          label: 'hp-server',
          online: true,
        ),
      ],
    ),
  );

  KeelTicketsViewModel tickets() => KeelTicketsService.instance.notifier;

  setUp(() {
    // Back to a signed-out PC that is not a node: signing out is also what
    // makes «Por hacer» forget the previous test's tickets.
    KeelApiService.client.notifier.detach();
    KeelAccountService.instance.notifier.updateState(const KeelAccountState());
    DesktopNodeService.instance.notifier.updateState(const DesktopNodeState());
    KeelNodesService.instance.notifier.clear();
    sent = [];
    answer = (_) => http.Response(
      jsonEncode([
        _ticket('t1', project: 'aulamas-api'),
        _ticket('t2', project: 'aulamas-portal'),
        _ticket('t3', project: 'aulamas-api'),
      ]),
      200,
    );
  });

  test('lists the discovered tickets with the person session, by project',
      () async {
    signIn();
    nodeOn();

    await tickets().refresh();

    final request = sent.single;
    expect(request.method, 'GET');
    expect(request.url.path, '/v1/keel-bot/tickets');
    expect(request.url.queryParameters, {
      'status': 'discovered',
      'limit': '500',
    });
    expect(request.headers['Authorization'], 'Bearer kat_person');
    final state = tickets().data;
    expect(state.failure, isNull);
    expect(state.projects, ['aulamas-api', 'aulamas-portal']);
    expect(
      state.groups.map((group) => (group.project, group.tickets.length)),
      [('aulamas-api', 2), ('aulamas-portal', 1)],
    );
    expect(state.tickets.first.description, 'What to do in t1');
  });

  test('filtering by project asks keel-api for that project only', () async {
    signIn();
    await tickets().refresh();

    await tickets().filterBy('aulamas-portal');

    expect(sent.last.url.queryParameters, {
      'status': 'discovered',
      'project': 'aulamas-portal',
      'limit': '500',
    });
  });

  test('launching sends the chosen node, implement and the note, never a '
      'workflow, and the ticket shows queued with its task', () async {
    signIn();
    nodeOn();
    serverOnline();
    await tickets().refresh();
    answer = (_) => http.Response(
      jsonEncode(
        _ticket(
          't1',
          project: 'aulamas-api',
          status: 'queued',
          task: {
            'id': 'task-9',
            'status': 'todo',
            'node_id': 'hp-server',
            'step': null,
          },
        ),
      ),
      200,
    );

    tickets().editNote('t1', 'Start with the week 13 exercises');
    await tickets().launch('t1', 'hp-server');

    final request = sent.last;
    expect(request.method, 'POST');
    expect(request.url.path, '/v1/keel-bot/tickets/t1/queue');
    expect(jsonDecode(request.body), {
      'node_id': 'hp-server',
      'mode': 'implement',
      'note': 'Start with the week 13 exercises',
    });
    final launched = tickets().data.tickets.firstWhere((t) => t.id == 't1');
    expect(launched.status, KeelTicketStatus.queued);
    expect(launched.task?.id, 'task-9');
    expect(launched.task?.status, RemoteTaskStatus.todo);
    expect(tickets().data.isWorking('t1'), isFalse);
  });

  test('launching on a node that is not online sends nothing and says why',
      () async {
    signIn();
    await tickets().refresh();
    final before = sent.length;

    await tickets().launch('t1', 'mac-desktop');

    expect(sent.length, before);
    expect(tickets().data.failure?.kind, KeelApiFailureKind.noOnlineNode);
    expect(tickets().data.tickets.first.status, KeelTicketStatus.discovered);
  });

  test('skipping posts to skip and the ticket leaves the list', () async {
    signIn();
    await tickets().refresh();
    answer = (_) => http.Response(
      jsonEncode(_ticket('t2', project: 'aulamas-portal', status: 'skipped')),
      200,
    );

    await tickets().skip('t2');

    expect(sent.last.method, 'POST');
    expect(sent.last.url.path, '/v1/keel-bot/tickets/t2/skip');
    expect(tickets().data.tickets.map((t) => t.id), ['t1', 't3']);
  });

  test('a 403 from keel-api is shown, not swallowed', () async {
    signIn();
    answer = (_) => http.Response(jsonEncode({'error': 'Forbidden'}), 403);

    await tickets().refresh();

    expect(tickets().data.failure?.kind, KeelApiFailureKind.forbidden);
    expect(tickets().data.failure?.serverMessage, 'Forbidden');
    expect(tickets().data.loading, isFalse);
  });

  test('without an account session nothing is asked of keel-api', () async {
    // The client could send: only the view model's session check stops it.
    KeelApiService.client.notifier
      ..useHttpClient(
        MockClient((request) async {
          sent.add(request);
          return answer(request);
        }),
      )
      ..point(_origin, tokens: _PersonSession());

    await tickets().refresh();

    expect(sent, isEmpty);
    expect(tickets().data.isSignedIn, isFalse);
    expect(tickets().data.tickets, isEmpty);
  });
}
