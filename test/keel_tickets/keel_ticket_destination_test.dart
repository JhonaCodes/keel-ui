import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_remote/model/desktop_node_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_tickets/ui/view/keel_tickets_view.dart';

class _PersonSession implements AccessTokenSource {
  @override
  Future<String?> accessToken() async => 'kat_person';

  @override
  Future<String?> renew() async => null;
}

const _origin = 'https://api.example.com';

Map<String, Object?> _ticket({
  String status = 'discovered',
  Map<String, Object?>? task,
}) => <String, Object?>{
  'id': 't1',
  'ticket_id': 'AM-t1',
  'title': 'Ticket t1',
  'project': 'aulamas-api',
  'status': status,
  'source': 'app',
  'source_name': 'Keel',
  'description': 'What to do in t1',
  'created_at': '2026-12-10 18:42:00',
  'task': task,
};

const _nodes = <Map<String, Object?>>[
  {'id': 'hp-server', 'kind': 'server', 'label': 'hp-server', 'online': true},
  {'id': 'mac-desktop', 'kind': 'desktop', 'label': 'Mac', 'online': true},
  {'id': 'old-server', 'kind': 'server', 'label': 'old', 'online': false},
];

void main() {
  late List<http.Request> sent;

  List<http.Request> posts() =>
      sent.where((request) => request.method == 'POST').toList();

  http.Response answer(http.Request request) => switch (request.url.path) {
    '/v1/keel-bot/nodes' => http.Response(jsonEncode(_nodes), 200),
    '/v1/keel-bot/tickets/t1/queue' => http.Response(
      jsonEncode(
        _ticket(
          status: 'queued',
          task: {
            'id': 'task-9',
            'status': 'todo',
            'node_id': jsonDecode(request.body)['node_id'],
          },
        ),
      ),
      200,
    ),
    _ => http.Response(jsonEncode([_ticket()]), 200),
  };

  setUp(() {
    sent = [];
    KeelNodesService.instance.notifier.clear();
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
    // This PC is a node too: the launch must still wait for a choice.
    DesktopNodeService.instance.notifier.updateState(
      const DesktopNodeState(
        status: DesktopNodeStatus.on,
        nodeId: 'mac-desktop',
      ),
    );
  });

  testWidgets('Lanzar sends nothing until a destination is chosen, then '
      'launches on the chosen node and shows it', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: KeelTicketsView()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanzar'));
    await tester.pumpAndSettle();

    expect(posts(), isEmpty, reason: 'nothing starts before a choice');
    expect(find.text('hp-server · keel-server'), findsOneWidget);
    expect(find.text('Mac · keel-ui'), findsOneWidget);
    expect(find.text('old · keel-server'), findsNothing);

    await tester.tap(find.text('hp-server · keel-server'));
    await tester.pumpAndSettle();

    final launch = posts().single;
    expect(launch.url.path, '/v1/keel-bot/tickets/t1/queue');
    expect(jsonDecode(launch.body)['node_id'], 'hp-server');
    expect(
      find.textContaining('hp-server', findRichText: true),
      findsOneWidget,
      reason: 'the launched ticket shows the node its task runs on',
    );
  });
}
