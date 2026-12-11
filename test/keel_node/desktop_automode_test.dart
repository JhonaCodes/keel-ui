import 'dart:convert';
import 'package:keel_core/integrations/node_link/node_link.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/automode/service/ticket_reader.dart';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'heartbeat advertises only the shared project and never includes private names, paths or contents',
    () async {
      KeelStore.instance = _MemoryStore();
      final projects = ProjectsStore.instance;
      await projects.ready;
      final api = _Catalog();
      final shared = Project(
        id: 'shared',
        name: 'Shared',
        purpose: 'internal',
        workingDirectory: '/never/send/this',
        createdAt: DateTime.now(),
      );
      final private = Project(
        id: 'local',
        name: 'Private name',
        purpose: 'secret',
        workingDirectory: '/private/path',
        createdAt: DateTime.now(),
      );
      projects.updateState(projects.data.copyWith(projects: [private, shared]));
      await recordNewDesktopProjectAccess(
        shared.id,
        shared: true,
        origin: api.nodeId,
      );
      await recordNewDesktopProjectAccess(
        private.id,
        shared: false,
        origin: api.nodeId,
      );
      await expectLater(
        recordNewDesktopProjectAccess(
          private.id,
          shared: true,
          origin: api.nodeId,
        ),
        throwsStateError,
      );
      final visible = await sharedDesktopProjects(api);
      expect(visible.single, containsPair('id', 'shared'));
      expect(visible.single, containsPair('origin_node_id', api.nodeId));
      final wire = jsonEncode(visible);
      for (final hidden in [
        'local',
        'Private name',
        'secret',
        '/private/path',
        'internal',
        '/never/send',
      ]) {
        expect(wire, isNot(contains(hidden)));
      }
    },
  );
  test(
    'publisher snapshots legacy projects once, filters private groups, and publishes deletions offline',
    () async {
      final db = _MemoryStore();
      KeelStore.instance = db;
      final store = ProjectsStore.instance;
      await store.ready;
      Project project(String id) => Project(
        id: id,
        name: id,
        purpose: '',
        workingDirectory: '',
        createdAt: DateTime.now(),
      );
      final legacy = project('legacy');
      final private = project('private');
      final api = _OfflineCatalog();
      store.updateState(store.data.copyWith(projects: [legacy, private]));
      await recordNewDesktopProjectAccess(
        private.id,
        shared: false,
        origin: api.nodeId,
      );
      expect(await sharedDesktopProjects(api), isEmpty);
      await enableDesktopWorkspacePublisher(api.nodeId);
      expect(await isDesktopWorkspacePublisher(api.nodeId), isTrue);
      await db.put('sidebar_layout_project', {
        'id': 'project',
        'kind': 'project',
        'slots': [
          {
            'type': 'group',
            'id': 'g',
            'name': 'Team',
            'memberIds': ['legacy', 'private'],
            'collapsed': true,
          },
          {
            'type': 'group',
            'id': 'privateGroup',
            'name': 'Secret group',
            'memberIds': ['private'],
          },
        ],
      });
      store.updateState(
        store.data.copyWith(projects: [project('new'), legacy, private]),
      );
      await enableDesktopWorkspacePublisher(api.nodeId);
      final visible = await sharedDesktopProjects(api);
      expect(visible.map((p) => p['id']), ['legacy']);
      final manifest = await desktopWorkspaceManifest(visible);
      final group = (manifest['groups'] as List).single;
      expect(group, containsPair('projects', ['legacy']));
      expect(group, containsPair('collapsed', true));
      expect(group['color'], matches(r'^#[0-9A-F]{6}$'));
      expect(jsonEncode(manifest), isNot(contains('private')));
      store.updateState(store.data.copyWith(projects: []));
      final emptyGroup = await desktopWorkspaceManifest(
        await sharedDesktopProjects(api),
      );
      expect(emptyGroup['projects'], isEmpty);
      expect(
        (emptyGroup['groups'] as List).single,
        containsPair('projects', []),
      );
      await db.delete('sidebar_layout_project');
      expect(await desktopWorkspaceManifest(await sharedDesktopProjects(api)), {
        'projects': [],
        'groups': [],
      });
    },
  );

  test(
    'desktop keeps its own rule after restart and scopes remote control by project',
    () async {
      KeelStore.instance = _MemoryStore();
      final reader = TicketReader(
        command: (cmd, args, {workingDirectory}) async =>
            (exitCode: 0, output: '[]'),
      );
      var vm = AutomodeViewModel(reader: reader);
      final node = DesktopNodeIdentity.idFor('hp-server');
      expect(node, 'hp-server-desktop');
      Future<Map<String, Object?>> act(
        String action, {
        String project = 'p1',
        Map<String, Object?> extra = const {},
      }) => vm.remoteAction(
        {'action': action, ...extra},
        projectId: project,
        origin: 'mac-origin',
        node: node,
      );
      final created = await act(
        'save',
        extra: {
          'watcher': {
            'id': 'w',
            'source': 'github',
            'keelProjectId': 'p1',
            'githubRepo': 'owner/repo',
            'branch': 'release/1.2',
            'workflow': 'Fix',
            'labels': ['ios'],
            'enabled': false,
          },
        },
      );
      expect(
        (created['watchers'] as List).single,
        containsPair('branch', 'release/1.2'),
      );
      expect((await act('status', project: 'p2'))['watchers'], isEmpty);
      await expectLater(
        act('remove', project: 'p2', extra: {'id': 'w'}),
        throwsStateError,
      );
      await act('resume', extra: {'id': 'w'});
      await act('pause', extra: {'id': 'w'});
      await Future<void>.delayed(Duration.zero);
      vm.dispose();
      vm = AutomodeViewModel(reader: reader);
      final restored = (await act('status'))['watchers'] as List;
      expect(restored.single, containsPair('enabled', false));
      expect(restored.single, containsPair('workflow', 'Fix'));
      expect(restored.single, containsPair('owner', node));
      expect((await act('remove', extra: {'id': 'w'}))['watchers'], isEmpty);
      vm.dispose();
    },
  );
}

class _MemoryStore implements KeelStore {
  final Map<String, Map<String, dynamic>> records = {};

  @override
  Future<void> put(String key, Map<String, dynamic> data) async =>
      records[key] = data;

  @override
  Future<Map<String, dynamic>?> get(String key) async => records[key];

  @override
  Future<void> delete(String key) async => records.remove(key);

  @override
  Future<List<Map<String, dynamic>>> getAllWithPrefix(String prefix) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) entry.value,
  ];

  @override
  Future<List<({String key, Map<String, dynamic> data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) (key: entry.key, data: entry.value),
  ];

  @override
  Future<void> replaceAllWithPrefix(
    String prefix,
    List<Map<String, dynamic>> items,
  ) async {
    records.removeWhere((key, _) => key.startsWith(prefix));
    for (final item in items) {
      records['$prefix${item['id']}'] = item;
    }
  }
}

class _Catalog implements KeelApiClient {
  @override
  String get nodeId => 'hp-server-desktop';
  @override
  Future<String?> api(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async => '[{"id":"local","remote_access":true,"origin_node_id":"other"}]';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OfflineCatalog extends _Catalog {
  @override
  Future<String?> api(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async => null;
}
