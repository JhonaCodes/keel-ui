part of '../keel_node.dart';

/// This PC as a keel-api node, while it is connected: the session engine
/// ([CoreEngine]) over the person's own projects, the node's projection
/// ([ProjectionHolder]), its Keel AI ([DesktopKeelAi]), «Aceptar todo»
/// ([NodeAutoApprove]), and the [NodeLink] that takes the app's tasks,
/// reports what the sessions do and sends how the PC is doing.
///
/// Its files live in `<app support>/node_link/`: `tasks.json` (which task
/// follows what, so a restart resumes reporting where it left off),
/// `event-seq` (the order of the node's events across restarts),
/// `auto-approve.json` (the sessions with «Aceptar todo» on) and `keel_ai/`
/// (Keel AI's conversations). The projection is not kept: it starts empty
/// and is rebuilt from the sessions the engine has, whose ids do not change,
/// so every event the link already posted keeps its key.
final class DesktopNodeRuntime {
  DesktopNodeRuntime({required this.credentials, required this.log});

  /// The task types this PC takes besides the link's own: the ones only
  /// another kind of node runs, refused before they can reach this PC's
  /// sessions, Keel AI's chat ([keelAi], null while it is not running),
  /// Laya forms and the node commands ([DesktopNodeAdmin]).
  ///
  /// [api] is this node's keel-api client (null while it has no link): with
  /// it, every authorization a session on this PC asks — a tool's permission,
  /// a step to approve — is also filed in keel-api, so the owner gets it on
  /// the phone and the web, and decides it from any of them; the decision
  /// reaches the session as an `approval.decide` task. Same as keel-server.
  static List<NodeTaskHandler> handlersFor(
    NodeKeelAiChat? Function() keelAi, {
    KeelApiClient? Function()? api,
  }) => [
    const ServerOnlyTasks(),
    const DesktopAutomodeTasks(),
    ApprovalTasks(
      sessions: SessionApprovals(HttpApprovalSink(link: api ?? () => null)),
    ),
    NodeKeelAiTasks(keelAi: keelAi),
    // Laya forms from the phone, answered with this PC's vault.
    const LayaFormTasks(),
    // The phone's commands about this node (`node.*`): its log and
    // projects; update, restart and deploys refused with why.
    NodeAdminTasks(const DesktopNodeAdmin()),
  ];

  static const String folderName = 'node_link';
  static const String tasksFileName = 'tasks.json';
  static const String seqFileName = 'event-seq';
  static const String autoApproveFileName = 'auto-approve.json';

  /// The [calls] entry of the task queue (`GET tasks/pending` every five
  /// seconds, and each task's own calls).
  static const String pollEndpoint = 'tasks';

  /// The [calls] entry of the status report (`PUT nodes/{id}/status`, every
  /// 30 seconds), which also keeps the node online for the app.
  static const String statusEndpoint = 'nodes';

  /// Who this node is, where, and its token: read once from its owner-only
  /// file, then from memory on every call.
  final KeelNodeCredentials credentials;

  /// Every call and every task's turn, in memory.
  final NodeMemoryLog log;

  CoreEngine? _engine;
  ProjectionHolder? _holder;
  NodeAutoApprove? _autoApprove;
  DesktopKeelAi? _keelAi;
  NodeLink? _link;
  Timer? _heartbeat;

  /// What the last call to each keel-api endpoint answered (`tasks`,
  /// `nodes`, `sessions`…); empty while the link is not running.
  Map<String, KeelApiCallRecord> get calls => _link?.client.calls ?? const {};

  /// This node's keel-api client while it is linked, for whatever else on
  /// this PC files things in keel-api as the node (GPT MCP's approvals).
  KeelApiClient? get apiClient => _link?.client;

  /// Whether Keel AI runs on this node: the app chats with it, and the work
  /// naming no workflow goes to it.
  bool get keelAiRunning => _keelAi != null;

  /// The sessions still going with «Aceptar todo» on.
  List<({String sessionId, String project, String title})>
  get autoApprovedSessions {
    final autoApprove = _autoApprove;
    final holder = _holder;
    if (autoApprove == null || holder == null) return const [];
    return [
      for (final session in holder.projection.sessions.values)
        if (!session.finished && autoApprove.autoApproved(session.id))
          (
            sessionId: session.id,
            project: session.project,
            title: session.title,
          ),
    ];
  }

  /// Starts the engine, the projection and the link, and takes the app's
  /// tasks from now on. Why not, when it could not.
  Future<Result<void, String>> start() async {
    final directory = p.join(
      (await getApplicationSupportDirectory()).path,
      folderName,
    );
    final tasksFile = p.join(directory, tasksFileName);
    try {
      await Directory(directory).create(recursive: true);
      final stamper = await EventStamper.open(
        credentials.nodeId,
        p.join(directory, seqFileName),
      );
      // «Aceptar todo» answers through the host, which reads the projection
      // the holder hands it every event of: each needs the other.
      late final ProjectionHolder holder;
      late final KeelUiNodeHost host;
      final autoApprove = _autoApprove = NodeAutoApprove(
        nodeId: credentials.nodeId,
        statePath: p.join(directory, autoApproveFileName),
        projection: () => holder.projection,
        run: (command) => host.run(command, from: 'auto-approve'),
        link: () => _link,
        log: log,
      );
      await autoApprove.load();
      holder = _holder = ProjectionHolder(
        stamper: stamper,
        onEvent: autoApprove.onEvent,
      );
      final engine = _engine = CoreEngine();
      host = KeelUiNodeHost(
        engine: engine,
        projection: () => holder.projection,
        log: log,
        keelAi: () => _keelAi?.chat,
        autoApprove: autoApprove,
      );
      holder.follow(engine);
      await engine.start();
      holder.reconcile(engine);
      final keelAi = await DesktopKeelAi.start(
        directory: directory,
        nodeId: credentials.nodeId,
        host: host,
        link: () => _link,
        log: log,
      );
      switch (keelAi) {
        case Ok(:final data):
          _keelAi = data;
        case Err(:final error):
          // The node runs without it: the app's Keel AI tasks fail with why.
          log.add('keelai', 'Keel AI did not start: $error', level: 'error');
      }
      final client = HttpKeelApiClient(
        apiUrl: credentials.apiUrl,
        nodeId: credentials.nodeId,
        credentials: IssuedNodeToken(() => credentials.token),
        log: log,
      );
      DesktopPeerWorkspace.instance.attach(client);
      final link = _link = NodeLink(
        client: client,
        host: host,
        statePath: tasksFile,
        handlers: handlersFor(() => _keelAi?.chat, api: () => _link?.client),
        work: [NodeKeelAiWork(() => _keelAi?.chat)],
      );
      final snapshot = DesktopNodeSnapshot(projection: () => holder.projection);
      var reporting = false;
      Future<void> report() async {
        if (reporting) return;
        reporting = true;
        try {
          if (Platform.environment['KEEL_PUBLISH_WORKSPACE'] == '1') {
            await enableDesktopWorkspacePublisher(client.nodeId);
          }
          List<Map<String, dynamic>>? projects;
          try {
            projects = await sharedDesktopProjects(client);
            await AutomodeService.instance.notifier.rememberSharedOrigins({
              for (final p in projects)
                p['id'] as String: p['origin_node_id'] as String,
            });
          } catch (_) {
            // Keep the last acknowledged catalog when the route is unavailable.
          }
          if (!identical(_link, link)) return;
          if (projects != null &&
              await isDesktopWorkspacePublisher(client.nodeId)) {
            try {
              final manifest = await desktopWorkspaceManifest(projects);
              final response = await client.call(
                'workspace-catalog',
                'PUT',
                'nodes/workspace-catalog',
                manifest,
              );
              if (response.status != 204 && response.status != 200) {
                log.add(
                  'catalog',
                  'Catalog publication returned HTTP ${response.status}. Retrying on next heartbeat.',
                  level: 'error',
                );
              }
            } catch (e) {
              log.add(
                'catalog',
                'Catalog publication unavailable: $e',
                level: 'error',
              );
            }
          }
          if (projects != null) {
            unawaited(DesktopPeerWorkspace.instance.sync(projects, log));
          }
          await client.api('PUT', 'nodes/${client.nodeId}/status', {
            'status': await snapshot.measure(),
            if (projects != null) 'projects': projects.take(200).toList(),
          });
        } catch (e) {
          log.add('node', 'Status report unavailable: $e', level: 'error');
        } finally {
          reporting = false;
        }
      }

      AutomodeService.instance.notifier.claim =
          (watcher, ticket, origin) async {
            final result = await client
                .call('automode', 'POST', 'nodes/automode/claims', {
                  'projectId': watcher.keelProjectId,
                  'originNodeId': origin,
                  'source': watcher.source.name,
                  'ticketUrl': ticket.url,
                  'watcherId': watcher.id,
                });
            return result.status == 200 &&
                (jsonDecode(result.text) as Map)['claimed'] == true;
          };
      unawaited(report());
      _heartbeat = Timer.periodic(
        NodeStatusReporter.interval,
        (_) => unawaited(report()),
      );
      await link.start();
      await ProjectsStore.instance.ready;
      await SupervisorFleet.instance.attach(client, host);
      link.listenForTasks();
      log.add(
        'node',
        '${KeelUiNodeHost.nodeLabel} up as ${credentials.nodeId}',
        level: 'ok',
      );
      return Ok(null);
    } on FileSystemException catch (error) {
      await stop();
      return Err(error.message);
    } on FormatException catch (error) {
      await stop();
      return Err('$tasksFile is not readable: ${error.message}');
    }
  }

  /// Stops taking tasks, reports what it can in three seconds, stops Keel
  /// AI and its tools, and stops following the engine.
  Future<void> stop() async {
    final link = _link;
    if (link != null) SupervisorFleet.instance.detach(link.client);
    _link = null;
    DesktopPeerWorkspace.instance.attach(null);
    _heartbeat?.cancel();
    if (link != null) AutomodeService.instance.notifier.claim = null;
    await link?.stop();
    final keelAi = _keelAi;
    _keelAi = null;
    await keelAi?.stop();
    _autoApprove = null;
    await _holder?.close();
    _holder = null;
    await _engine?.stop();
    _engine = null;
  }
}
