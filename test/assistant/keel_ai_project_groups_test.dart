import 'dart:async';
import 'dart:convert';

import 'package:dart_mcp/server.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/sidebar_layout_viewmodel.dart';

const _kind = SidebarSectionKind.project;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  final now = DateTime(2026, 12, 12);

  Project project(String id, String name) => Project(
    id: id,
    name: name,
    purpose: '',
    workingDirectory: '/tmp/$name',
    createdAt: now,
  );

  Future<Map<String, Object?>> call(
    String name,
    Map<String, Object?> arguments,
  ) async {
    final result = await dispatchKeelAiTool(
      'keel-ai',
      CallToolRequest(name: name, arguments: arguments),
    );
    return jsonDecode((result.content.single as TextContent).text)
        as Map<String, Object?>;
  }

  SidebarLayoutViewModel layout() => SidebarLayoutService.instance.notifier;

  List<String> groupNames() => [
    for (final group in layout().groupsOf(_kind)) group.name,
  ];

  setUp(() async {
    await ProjectsService.instance.notifier.ready;
    ProjectsService.instance.notifier.updateState(
      ProjectsState(
        projects: [
          project('id-api', 'sst-api'),
          project('id-ui', 'sst-ui'),
          project('id-web', 'web'),
        ],
      ),
    );
    // A fresh layout per test, still loading: the handler has to wait for
    // the load, or the load lands later and wipes what the tool wrote.
    SidebarLayoutService.instance.updateSilently(SidebarLayoutViewModel());
  });

  test(
    'create_project_group creates the named group with both projects',
    () async {
      final payload = await call('create_project_group', {
        'name': 'SST',
        'projects': ['sst-api', 'sst-ui'],
      });

      expect(payload['ok'], isTrue, reason: '${payload['message']}');
      await layout().ready;
      final groups = layout().groupsOf(_kind);
      expect(groups, hasLength(1));
      expect(groups.single.name, 'SST');
      expect(groups.single.memberIds, ['id-api', 'id-ui']);

      final listed = await call('list_project_groups', {});
      expect(listed['ok'], isTrue);
      expect(listed['message'], contains('SST'));
      expect(listed['message'], contains('sst-api'));
      expect(listed['message'], contains('sst-ui'));
    },
  );

  test('an unknown project is an error and creates no group', () async {
    final payload = await call('create_project_group', {
      'name': 'SST',
      'projects': ['sst-api', 'no-existe'],
    });

    expect(payload['ok'], isFalse);
    expect(payload['message'], contains('no-existe'));
    await layout().ready;
    expect(groupNames(), isEmpty);
  });

  test('a repeated group name fills the existing group', () async {
    await call('create_project_group', {
      'name': 'SST',
      'projects': ['sst-api'],
    });
    final payload = await call('create_project_group', {
      'name': 'SST',
      'projects': ['sst-ui'],
    });

    expect(payload['ok'], isTrue, reason: '${payload['message']}');
    final groups = layout().groupsOf(_kind);
    expect(groups, hasLength(1));
    expect(groups.single.memberIds, ['id-api', 'id-ui']);
  });

  test('waits for the layout load so the load never wipes the group', () async {
    final loading = _HeldLoadLayout();
    SidebarLayoutService.instance.updateSilently(loading);

    final pending = call('create_project_group', {
      'name': 'SST',
      'projects': ['sst-api', 'sst-ui'],
    });
    // Give a handler that does not wait every chance to write first.
    for (var tick = 0; tick < 10; tick++) {
      await Future<void>.delayed(Duration.zero);
    }
    loading.finishLoad();
    final payload = await pending;

    expect(payload['ok'], isTrue, reason: '${payload['message']}');
    await loading.ready;
    final groups = loading.groupsOf(_kind);
    expect(groups, hasLength(1));
    expect(groups.single.name, 'SST');
    expect(groups.single.memberIds, ['id-api', 'id-ui']);
  });

  test('move and ungroup work by name and reject unknown groups', () async {
    await call('create_project_group', {
      'name': 'SST',
      'projects': ['sst-api'],
    });

    final unknown = await call('move_project_to_group', {
      'project': 'web',
      'group': 'Personal',
    });
    expect(unknown['ok'], isFalse);
    expect(unknown['message'], contains('Personal'));

    final moved = await call('move_project_to_group', {
      'project': 'web',
      'group': 'SST',
    });
    expect(moved['ok'], isTrue, reason: '${moved['message']}');
    expect(layout().groupsOf(_kind).single.memberIds, ['id-api', 'id-web']);

    final ungrouped = await call('ungroup_project', {'project': 'sst-api'});
    expect(ungrouped['ok'], isTrue, reason: '${ungrouped['message']}');
    expect(layout().groupOf(_kind, 'id-api'), isNull);
    expect(layout().groupsOf(_kind).single.memberIds, ['id-web']);
  });
}

/// A layout whose startup load stays in flight until the test releases it,
/// like a slow disk at app start.
class _HeldLoadLayout extends SidebarLayoutViewModel {
  final _held = Completer<void>();
  Future<void>? _load;

  void finishLoad() => _held.complete();

  @override
  Future<void> get ready => _load ??= _held.future.then((_) => super.ready);
}
