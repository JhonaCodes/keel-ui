import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, mapEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/engine/core_engine.dart';
import 'package:keel_core/integrations/node_link/node_link.dart';
import 'package:keel_ui/src/integrations/keel_api/keel_api.dart'
    as ui
    show KeelApiClient;
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';

import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/integrations/keel_api/keel_api.dart'
    show
        AccessTokenSource,
        KeelApiService,
        KeelApiPaths,
        KeelJson,
        KeelNodeCredentials;
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_record.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';
import 'package:keel_ui/src/modules/keel_approvals/repository/approvals_repository.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';
import 'package:keel_ui/src/modules/keel_remote/repository/keel_auth_repository.dart';
import 'package:keel_ui/src/modules/keel_remote/repository/remote_tasks_repository.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

class _Token implements AccessTokenSource {
  const _Token(this._value);
  final String _value;

  @override
  Future<String?> accessToken() async => _value;
  @override
  Future<String?> renew() async => null;
}

const _approvals = ApprovalsRepository();
const _tasks = RemoteTasksRepository();

final class _IsolatedClient implements KeelApiClient {
  _IsolatedClient(this.client);
  final HttpKeelApiClient client;
  RemoteTask? expected;
  int deliveries = 0;

  // A single poll can return a whole batch. Never expose a second task
  // (even one enqueued after the account-side check) to NodeLink.
  void checkBatch(String? response) {
    final task = expected;
    if (task == null || deliveries != 0) fail('Unexpected poll');
    final rows = jsonDecode(response ?? 'null');
    if (rows is! List || rows.length != 1) fail('Unexpected task batch');
    final row = RemoteTask.fromJson(rows.single as Map<String, dynamic>);
    expect(row.id, task.id);
    expect(row.type, task.type);
    if (row.nodeId != null) expect(row.nodeId, task.nodeId);
    final payload = KeelJson.decodeObject(row.payloadJson);
    if (payload.isEmpty ||
        !mapEquals(payload, KeelJson.decodeObject(task.payloadJson))) {
      fail('Unexpected task payload');
    }
    deliveries++;
  }

  @override
  String get nodeId => client.nodeId;
  @override
  Uri get apiUrl => client.apiUrl;
  @override
  bool get enrolled => client.enrolled;
  // IssuedNodeToken is already provisioned. No pairing or token rotation.
  @override
  Future<void> enroll() async {
    if (!client.enrolled) fail('Node must already be enrolled');
  }

  @override
  Map<String, KeelApiCallRecord> get calls => client.calls;
  @override
  void close() => client.close();

  @override
  Future<String?> send(
    String key,
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final text = await client.send(key, method, path, body);
    if (path.startsWith('tasks/pending')) checkBatch(text);
    return text;
  }

  @override
  Future<String?> api(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final text = await client.api(method, path, body);
    if (path.startsWith('tasks/pending')) checkBatch(text);
    return text;
  }

  @override
  Future<KeelApiAnswer> call(
    String key,
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final answer = await client.call(key, method, path, body);
    if (path.startsWith('tasks/pending')) checkBatch(answer.text);
    return answer;
  }

  @override
  Future<bool> finishTask(
    String id, {
    required bool failed,
    required Map<String, Object?> result,
  }) {
    expect(id, expected?.id);
    return client.finishTask(id, failed: failed, result: result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _nodeId = 'KEEL_APPROVAL_TEST_NODE_ID';
const _nodeToken = 'KEEL_APPROVAL_TEST_NODE_TOKEN';
const _ownerToken = 'KEEL_APPROVAL_TEST_OWNER_TOKEN';
const _accountId = 'KEEL_APPROVAL_TEST_ACCOUNT_ID';

void _checkConfiguration(Map<String, String> env) {
  const names = [_nodeId, _nodeToken, _ownerToken, _accountId];
  final missing = names.where((name) => (env[name] ?? '').trim().isEmpty);
  if (missing.isNotEmpty) fail('Missing ${missing.join(', ')}');
}

// The node token must read a closed approval belonging to the test account.
// A configured node ID alone does not prove which queue the token opens.
Future<void> _checkIsolation(KeelNodeCredentials node, String accountId) async {
  final me = await const KeelAuthRepository().me();
  expect(me.data.$1.id == accountId, isTrue, reason: 'Wrong test account');
  final owner = KeelApiService.client.notifier;
  final nodes = await owner.getList(KeelApiPaths.nodes);
  expect(nodes.data.length, 1);
  final desktop = nodes.data.single;
  expect(desktop['id'], node.nodeId);
  expect(desktop['kind'], 'desktop');
  if (desktop['online'] != false) fail('Test node is active or unverified');
  expect(
    desktop['projects'] == null ||
        desktop['projects'] is List && (desktop['projects'] as List).isEmpty,
    isTrue,
  );
  final page = (await _approvals.list(status: 'all', limit: 200)).data;
  expect(page.pending, 0);
  expect(page.approvals.length, lessThan(200));
  expect(
    page.approvals.any(
      (a) =>
          a.status == ApprovalStatus.deciding ||
          a.status == ApprovalStatus.pending,
    ),
    isFalse,
  );
  final proof = page.approvals
      .where(
        (a) =>
            a.nodeId == node.nodeId &&
            a.id.isNotEmpty &&
            (a.status == ApprovalStatus.approved ||
                a.status == ApprovalStatus.denied),
      )
      .firstOrNull;
  if (proof == null) {
    fail(
      'Test node identity requires a prior approved or denied request for this node',
    );
  }
  final reader = ui.KeelApiClient()
    ..point(node.origin, tokens: _Token(node.token));
  try {
    final row = await reader.getObject(
      '${KeelApiPaths.approvals}/${Uri.encodeComponent(proof.id)}',
    );
    if (!row.isOk) fail('Test node token not verified');
    expect(row.data['id'], proof.id);
    expect(row.data['node_id'], node.nodeId);
  } finally {
    reader.close();
  }
  expect(await _openTasks(), isEmpty);
}

Future<List<RemoteTask>> _openTasks() async {
  final rows = (await _tasks.list()).data;
  if (rows.length >= RemoteTasksRepository.pageSize) {
    fail('Incomplete task list');
  }
  return rows.where((task) => !task.isTerminal).toList();
}

Future<T> _waitFor<T>(Future<T?> Function() read, String stage) async {
  final watch = Stopwatch()..start();
  do {
    final value = await read();
    if (value != null) return value;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  } while (watch.elapsed < const Duration(seconds: 35));
  fail('Timeout waiting for $stage');
}

void _checkTask(RemoteTask task, ApprovalRecord approval, String decision) {
  expect(task.id, isNotEmpty);
  expect(task.type, 'approval.decide');
  expect(task.nodeId, approval.nodeId);
  final payload = KeelJson.decodeObject(task.payloadJson);
  expect(payload['approval_id'], approval.id);
  if (payload['external_id'] != approval.externalId) {
    fail('Task belongs to another request');
  }
  expect(payload['source'], approval.source);
  expect(payload['kind'], approval.kind);
  expect(payload['decision'], decision);
}

void main() {
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();
  final epoch = DateTime(2026, 9, 5);

  Project project(String sessionId) => Project(
    id: 'project',
    name: 'keel-ui',
    purpose: '',
    workingDirectory: '/tmp',
    createdAt: epoch,
    activeSessionId: sessionId,
    sessions: [
      Session(
        id: sessionId,
        title: 'Test session',
        createdAt: epoch,
        isRunning: true,
      ),
    ],
  );

  ProjectsViewModel vm() => ProjectsService.instance.notifier;

  Session session() => vm().data.projects.single.sessions.single;

  // A stopped session stays marked until its next run. Give each case its own.
  Future<void> open(String sessionId) async {
    // Wait for the empty initial load before installing the fixture.
    await vm().ready;
    final fixture = project(sessionId);
    vm().updateState(
      ProjectsState(projects: [fixture], selectedProjectId: fixture.id),
    );
  }

  Future<void> exercise(
    KeelNodeCredentials node,
    String decision,
    String id,
  ) async {
    await open(id);
    final dir = await Directory.systemTemp.createTemp('keel_approval_');
    final client = HttpKeelApiClient(
      apiUrl: node.apiUrl,
      nodeId: node.nodeId,
      credentials: IssuedNodeToken(() => node.token),
    );
    final engine = CoreEngine();
    final holder = ProjectionHolder(
      stamper: await EventStamper.open(node.nodeId, '${dir.path}/event-seq'),
    );
    holder.follow(engine);
    await engine.start();
    holder.reconcile(engine);
    final host = KeelUiNodeHost(
      engine: engine,
      projection: () => holder.projection,
    );
    final guarded = _IsolatedClient(client);
    final link = NodeLink(
      client: guarded,
      host: host,
      statePath: '${dir.path}/tasks.json',
      handlers: DesktopNodeRuntime.handlersFor(() => null, api: () => client),
    );
    var stopped = false;
    try {
      await link.start();
      // No background listener. Check the task on the account side before
      // polling once, only on the verified, dedicated fixture node.
      final answer = vm().decideToolUse(
        projectId: 'project',
        sessionId: id,
        profileId: 'dev',
        toolName: 'Bash',
        toolInput: 'echo approval-test',
      );
      final draft = await _waitFor<ApprovalRecord>(() async {
        final pending = session().pendingDecisions.singleOrNull;
        if (pending == null) return null;
        final page = (await _approvals.list(
          status: 'pending',
          limit: 200,
        )).data;
        final matches = page.approvals.where(
          (a) => a.externalId == '$id:${pending.id}',
        );
        if (matches.isEmpty) return null;
        expect(page.pending, 1);
        return matches.single;
      }, 'pending $id');
      expect(draft.id, isNotEmpty);
      expect(draft.nodeId, node.nodeId);
      expect(draft.status, ApprovalStatus.pending);
      expect(draft.kind, 'session.permission');
      expect(draft.source, isNotEmpty);
      if (draft.sessionId != null) expect(draft.sessionId, id);
      if (draft.detail.sessionId.isNotEmpty) expect(draft.detail.sessionId, id);
      if (draft.detail.decisionId.isNotEmpty) {
        expect(draft.externalId, '$id:${draft.detail.decisionId}');
      }
      final accepted = (await _approvals.decide(
        draft.id,
        approve: decision == 'approve',
      )).data;
      expect(accepted.id, draft.id);
      expect(accepted.externalId, draft.externalId);
      expect(accepted.nodeId, node.nodeId);
      expect(accepted.status, ApprovalStatus.deciding);
      expect(accepted.decision, decision);
      final task = (await _openTasks()).single;
      _checkTask(task, draft, decision);
      expect(task.workerId, isNull);
      guarded.expected = task;
      await link.pollOnce();
      expect(guarded.deliveries, 1);
      final reply = await answer.timeout(const Duration(seconds: 15));
      expect(reply.allow, decision == 'approve');
      final done = await _waitFor<RemoteTask>(() async {
        final row = (await _tasks.byId(task.id)).data;
        return row.isTerminal ? row : null;
      }, 'task ${task.id}');
      expect(done.id, task.id);
      expect(done.workerId, node.nodeId);
      expect(done.status, RemoteTaskStatus.done);
      _checkTask(done, draft, decision);
      await link.stop();
      stopped = true;
      expect(session().pendingDecisions, isEmpty);
      expect(session().grantedTools, isEmpty);
      final history = (await _approvals.list(
        status: ApprovalsRepository.allStatuses,
        limit: 200,
      )).data;
      expect(history.pending, 0);
      final confirmed = history.approvals
          .where((a) => a.id == draft.id || a.externalId == draft.externalId)
          .single;
      expect(confirmed.id, draft.id);
      expect(confirmed.externalId, draft.externalId);
      expect(confirmed.nodeId, node.nodeId);
      expect(confirmed.decision, decision);
      expect(
        confirmed.status,
        decision == 'approve' ? ApprovalStatus.approved : ApprovalStatus.denied,
      );
      debugPrint(
        '${node.apiUrl.host} ${client.nodeId} ${confirmed.externalId} '
        '${confirmed.id} ${draft.status.wire} -> ${accepted.status.wire} '
        '-> approval.decide ${task.id} allow=${reply.allow} '
        '-> ${confirmed.status.wire} ${done.status.wireValue}',
      );
    } finally {
      if (!stopped) await link.stop();
      await holder.close();
      await engine.stop();
      vm().stopSession('project', id);
      await dir.delete(recursive: true);
    }
  }

  test('reports all missing or blank test references without values', () {
    expect(
      () => _checkConfiguration({_nodeToken: 'knt_fixture', _accountId: '  '}),
      throwsA(
        isA<TestFailure>().having(
          (e) => e.message,
          'reason',
          'Missing $_nodeId, $_ownerToken, $_accountId',
        ),
      ),
    );
    _checkConfiguration({
      _nodeId: 'desktop',
      _nodeToken: 'knt_fixture',
      _ownerToken: 'kat_fixture',
      _accountId: 'test',
    });
  });

  test('does not forward a mixed queue to the desktop', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close());
    final expected = {
      'id': 'only-this-task',
      'type': 'approval.decide',
      'payload_json': '{"approval_id":"a1"}',
    };
    final requests = <String>[];
    server.listen((request) async {
      requests.add('${request.method} ${request.uri.path}');
      await request.drain<void>();
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode([
          expected,
          {...expected, 'id': 'other'},
        ]),
      );
      await request.response.close();
    });
    final guarded = _IsolatedClient(
      HttpKeelApiClient(
        apiUrl: Uri.parse('http://127.0.0.1:${server.port}/v1/keel-bot/'),
        nodeId: 'desktop',
        credentials: IssuedNodeToken(() => 'knt_test'),
      ),
    )..expected = RemoteTask.fromJson(expected);
    addTearDown(guarded.close);
    await expectLater(
      guarded.send('tasks', 'GET', 'tasks/pending'),
      throwsA(
        isA<TestFailure>().having(
          (e) => e.message,
          'reason',
          'Unexpected task batch',
        ),
      ),
    );
    expect(guarded.deliveries, 0);
    expect(requests, ['GET /v1/keel-bot/tasks/pending']);
  });

  test('rejects a task with the right approval but a foreign session', () {
    final draft = ApprovalRecord.fromJson({
      'id': 'a1',
      'node_id': 'desktop',
      'external_id': 's1:request',
      'source': 'session',
      'kind': 'session.permission',
    });
    final task = RemoteTask.fromJson({
      'id': 't1',
      'type': 'approval.decide',
      'node_id': draft.nodeId,
      'payload_json': jsonEncode({
        'approval_id': draft.id,
        'external_id': 's2:request',
        'source': draft.source,
        'kind': draft.kind,
        'decision': 'approve',
      }),
    });
    expect(
      () => _checkTask(task, draft, 'approve'),
      throwsA(
        isA<TestFailure>().having(
          (e) => e.message,
          'reason',
          'Task belongs to another request',
        ),
      ),
    );
  });

  for (final decision in ['approve', 'deny']) {
    test('approval.decide $decision resolves the waiting session once', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final approvalId = 'a-$decision';
      final taskId = 't-$decision';
      var submissions = 0;
      var online = true;
      var hasHistory = false;
      final initialReads = <String>[];
      final endings = <String>[];
      final tasks = <Map<String, dynamic>>[];
      final results = <String>[];
      final record = <String, dynamic>{};
      final task = <String, dynamic>{};
      const proof = {'id': 'proof', 'node_id': 'desktop', 'status': 'denied'};
      final origin = 'http://127.0.0.1:${server.port}';
      addTearDown(() => server.close());
      // The loopback API echoes the session's correlation key and the
      // owner's decision. The desktop processes the resulting task.
      server.listen((req) async {
        if (!online && !hasHistory) {
          initialReads.add('${req.method} ${req.uri.path}');
        }
        final path = req.uri.path.replaceFirst('/v1/keel-bot/', '');
        expect(path, isNot('nodes/enroll'));
        final body = await utf8.decodeStream(req);
        Object data = {};
        if (path == KeelApiPaths.me) {
          data = {
            'account': {'id': 'test'},
          };
        }
        if (path == 'nodes') {
          data = [
            {'id': 'desktop', 'kind': 'desktop', 'online': online},
          ];
        }
        if (path == 'approvals/proof') {
          if (req.headers.value(HttpHeaders.authorizationHeader) ==
              'Bearer knt_test') {
            data = proof;
          } else {
            req.response.statusCode = HttpStatus.forbidden;
          }
        }
        if (path.startsWith('tasks/') && path != 'tasks/pending') {
          expect(path.split('/')[1], taskId);
        }
        if (path == 'tasks') data = [if (task.isNotEmpty) task];
        if (path == 'tasks/$taskId') data = task;
        if (path == 'approvals' && req.method == 'POST') {
          expect(++submissions, 1);
          record.addAll({
            ...jsonDecode(body) as Map<String, dynamic>,
            'id': approvalId,
            'node_id': 'desktop',
            'status': 'pending',
          });
          data = record;
          req.response.statusCode = 201;
        }
        if (path == 'approvals' && req.method == 'GET') {
          data = {
            'approvals': [if (hasHistory) proof, if (record.isNotEmpty) record],
            'pending': record['status'] == 'pending' ? 1 : 0,
          };
        }
        if (path == 'approvals/$approvalId/decision' && req.method == 'PUT') {
          final choice = (jsonDecode(body) as Map)['decision'];
          expect(record['status'], 'pending');
          expect(choice, decision);
          task.addAll({
            'node_id': 'desktop',
            'status': 'todo',
            'is_terminal': false,
            'id': taskId,
            'type': 'approval.decide',
            'source': 'app',
            'payload_json': jsonEncode({
              'approval_id': approvalId,
              'decision': choice,
              'source': record['source'],
              'kind': record['kind'],
              'external_id': record['external_id'],
            }),
          });
          tasks.add(task);
          record['status'] = 'deciding';
          record['decision'] = choice;
          data = record;
        }
        if (path == 'approvals/$approvalId/result' && req.method == 'PUT') {
          expect(record['status'], 'deciding');
          results.add((jsonDecode(body) as Map)['status'] as String);
          record['status'] = results.last;
          data = record;
        }
        if (path == 'tasks/pending') {
          data = tasks.toList();
          tasks.clear();
        }
        if (path == 'tasks/$taskId/done' || path == 'tasks/$taskId/fail') {
          endings.add(path);
          task.addAll({
            'status': path.endsWith('/done') ? 'done' : 'cancelled',
            'is_terminal': true,
            'worker_id': 'desktop',
          });
        }
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(data));
        await req.response.close();
      });
      final node = KeelNodeCredentials(
        origin: origin,
        nodeId: 'desktop',
        token: 'knt_test',
      );
      final owner = KeelApiService.client.notifier
        ..point(origin, tokens: const _Token('kat_test'));
      addTearDown(owner.detach);
      await expectLater(
        _checkIsolation(node, 'test'),
        throwsA(
          isA<TestFailure>().having(
            (e) => e.message,
            'reason',
            'Test node is active or unverified',
          ),
        ),
      );
      expect(submissions, 0);
      online = false;
      await expectLater(
        _checkIsolation(node, 'test'),
        throwsA(
          isA<TestFailure>().having(
            (e) => e.message,
            'reason',
            'Test node identity requires a prior approved or denied request for this node',
          ),
        ),
      );
      expect(initialReads, [
        'GET ${KeelApiPaths.me}',
        'GET ${KeelApiPaths.nodes}',
        'GET ${KeelApiPaths.approvals}',
      ]);
      expect(submissions, 0);
      hasHistory = true;
      final wrong = KeelNodeCredentials(
        origin: origin,
        nodeId: node.nodeId,
        token: 'knt_wrong',
      );
      await expectLater(
        _checkIsolation(wrong, 'test'),
        throwsA(
          isA<TestFailure>().having(
            (e) => e.message,
            'reason',
            'Test node token not verified',
          ),
        ),
      );
      expect(submissions, 0);
      await _checkIsolation(node, 'test');
      await exercise(node, decision, 's-$decision');
      expect(submissions, 1);
      expect(endings, ['tasks/$taskId/done']);
      expect(results, [decision == 'approve' ? 'approved' : 'denied']);
    }, timeout: const Timeout(Duration(minutes: 1)));
  }

  // No fallback to a signed-in account, the workstation's token or its queue.
  if (Platform.environment['KEEL_APPROVAL_E2E'] == '1') {
    test('deployed approval.decide on an isolated desktop', () async {
      final env = Platform.environment;
      _checkConfiguration(env);
      final node = KeelNodeCredentials(
        origin: KeelAccountState.defaultOrigin,
        nodeId: env[_nodeId]!,
        token: env[_nodeToken]!,
      );
      final ownerToken = env[_ownerToken]!;
      if (!node.token.startsWith('knt_') || !ownerToken.startsWith('kat_')) {
        fail('Expected separate node and account credentials');
      }
      final owner = KeelApiService.client.notifier
        ..point(node.origin, tokens: _Token(ownerToken));
      addTearDown(owner.detach);
      await _checkIsolation(node, env[_accountId]!);
      for (final decision in ['approve', 'deny']) {
        final id = 's-$decision-${DateTime.now().microsecondsSinceEpoch}';
        await exercise(node, decision, id);
      }
    }, timeout: const Timeout(Duration(minutes: 4)));
  }
}
