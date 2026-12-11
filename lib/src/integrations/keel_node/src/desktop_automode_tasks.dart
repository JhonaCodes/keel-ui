part of '../keel_node.dart';

/// Join the API's explicitly shared identities to the local project catalog.
Future<List<Map<String, dynamic>>> sharedDesktopProjects(
  KeelApiClient api,
) async {
  final store = KeelStore.instance!;
  final key = 'desktop_shared_catalog_${api.nodeId}';
  if (await isDesktopWorkspacePublisher(api.nodeId)) {
    return _localDesktopProjects(api.nodeId, {});
  }
  final origins = Map<String, String>.from(await store.get(key) ?? {});
  try {
    final raw = await api.api('GET', 'nodes/shared-projects');
    if (raw != null) {
      origins.clear();
      for (final entry in (jsonDecode(raw) as List).whereType<Map>()) {
        if (entry['remote_access'] == true &&
            entry['id'] is String &&
            entry['origin_node_id'] is String) {
          origins[entry['id'] as String] = entry['origin_node_id'] as String;
        }
      }
      await store.put(key, origins);
    }
  } on Exception {
    // While disconnected, keep serving the explicit local choices and the
    // last accepted remote identities.
  }
  return _localDesktopProjects(api.nodeId, origins);
}

const _publisherKey = 'desktop_workspace_publisher';

Future<bool> isDesktopWorkspacePublisher(String nodeId) async =>
    (await KeelStore.instance!.get(_publisherKey))?['origin'] == nodeId;

/// A one-time, owner-initiated migration of the CURRENT unscoped projects.
/// Later imports and additions continue to need their own sharing decision.
Future<void> enableDesktopWorkspacePublisher(String nodeId) async {
  final store = KeelStore.instance!;
  final projects = ProjectsStore.instance;
  await projects.ready;
  if (await isDesktopWorkspacePublisher(nodeId)) return;
  for (final project in projects.data.projects.toList()) {
    if (await store.get('$_accessPrefix${project.id}') != null) continue;
    await recordNewDesktopProjectAccess(
      project.id,
      shared: true,
      origin: nodeId,
    );
  }
  await store.put(_publisherKey, {'origin': nodeId});
}

Future<Map<String, Object?>> desktopWorkspaceManifest(
  List<Map<String, dynamic>> projects,
) async {
  final allowed = {for (final project in projects) project['id']};
  final data = await KeelStore.instance!.get('sidebar_layout_project');
  final slots = data == null
      ? const <SidebarSlot>[]
      : SidebarLayout.fromJson(data).slots;
  final knownShared = {
    ...allowed,
    for (final row in await KeelStore.instance!.entriesWithPrefix(
      _accessPrefix,
    ))
      if (row.data['shared'] == true) row.key.substring(_accessPrefix.length),
  };
  final groups = <Map<String, Object?>>[];
  for (final group in slots.whereType<SidebarGroupSlot>()) {
    final members = group.memberIds.where(allowed.contains).toList();
    if (group.memberIds.isNotEmpty &&
        !group.memberIds.any(knownShared.contains)) {
      continue;
    }
    final color = memberColorFor(authorPaletteIndex(group.id, const []));
    groups.add({
      'id': group.id,
      'name': group.name,
      'color':
          '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
      'collapsed': group.collapsed,
      'projects': members,
    });
  }
  return {'projects': projects, 'groups': groups};
}

Future<List<Map<String, dynamic>>> _localDesktopProjects(
  String nodeId,
  Map<String, String> origins,
) async {
  await ProjectsStore.instance.ready;
  final records = await KeelStore.instance!.entriesWithPrefix(_accessPrefix);
  for (final record in records) {
    final id = record.key.substring(_accessPrefix.length);
    if (record.data['shared'] == true && record.data['origin'] == nodeId) {
      origins[id] = nodeId;
    } else {
      origins.remove(id);
    }
  }
  return [
    for (final project in ProjectsStore.instance.data.projects)
      if (origins[project.id] case final String origin)
        {
          'id': project.id,
          'name': project.name,
          'remote_access': true,
          'origin_node_id': origin,
          'has_folder':
              project.workingDirectory.isNotEmpty &&
              Directory(project.workingDirectory).existsSync(),
          'workflows': ProjectsStore.instance
              .choosableWorkflowsOf(project)
              .map((w) => w.name)
              .take(30)
              .toList(),
          if (_publicCloneUrl(project.cloneUrl) case final String url)
            'clone_url': url,
        },
  ];
}

const _accessPrefix = 'desktop_project_access_';

String? _publicCloneUrl(String url) {
  final match = RegExp(
    r'^(?:https://github\.com/|git@github\.com:)([\w.-]+/[\w.-]+?)(?:\.git)?/?$',
  ).firstMatch(url);
  return match == null ? null : 'https://github.com/${match.group(1)}.git';
}

/// Legacy core clients store the explicit creation choice beside the project.
Future<void> recordNewDesktopProjectAccess(
  String id, {
  required bool shared,
  required String origin,
}) async {
  final db = KeelStore.instance!;
  final key = '$_accessPrefix$id';
  final saved = await db.get(key);
  if (saved != null &&
      (saved['origin'] != origin || saved['shared'] != shared)) {
    throw StateError('Project access is fixed at creation');
  }
  await db.put(key, {'origin': origin, 'shared': shared});
  if (!shared) return;
  final store = ProjectsStore.instance;
  final project = store.data.projects.where((p) => p.id == id).firstOrNull;
  if (project == null ||
      project.cloneUrl.isNotEmpty ||
      !Directory(project.workingDirectory).existsSync()) {
    return;
  }
  try {
    final result = await Process.run('git', [
      '-C',
      project.workingDirectory,
      'remote',
      'get-url',
      'origin',
    ]);
    if (result.exitCode != 0) return;
    if (_publicCloneUrl(result.stdout.toString().trim())
        case final String url) {
      store.setProjectCloneUrl(id, url);
    }
  } on ProcessException {
    // The owner can register a shared project before it has a Git remote.
  }
}

final class DesktopAutomodeTasks extends NodeTaskHandler {
  const DesktopAutomodeTasks();
  @override
  bool handles(String type) => type == 'automode';

  @override
  Future<void> take(
    NodeTaskContext ctx,
    String id,
    String type,
    Map<String, Object?> payload,
  ) async {
    try {
      final scope = payload['_keelScope'] as Map?;
      if (scope == null) throw StateError('Project unavailable');
      final catalog = await sharedDesktopProjects(ctx.client);
      final project = catalog
          .where(
            (p) =>
                p['id'] == scope['id'] &&
                p['origin_node_id'] == scope['origin'] &&
                (payload['project'] == p['name'] ||
                    payload['project'] == p['id']),
          )
          .single;
      final result = await AutomodeService.instance.notifier.remoteAction(
        payload,
        projectId: project['id'] as String,
        origin: project['origin_node_id'] as String,
        node: ctx.nodeId,
      );
      await ctx.finish(id, failed: false, result: result);
    } catch (_) {
      await ctx.finish(
        id,
        failed: true,
        result: {'error': 'Automode rule or shared project unavailable'},
      );
    }
  }
}
