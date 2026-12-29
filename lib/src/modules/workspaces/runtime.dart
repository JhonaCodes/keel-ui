import 'dart:io';
import 'dart:convert';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/context_mcp/context_mcp_server.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import '../logic_explorer/logic_actions.dart';
import 'registry.dart';
import 'tools/workspace_tools.dart';

class WorkspaceRuntime {
  WorkspaceRuntime(this.registry);
  static late WorkspaceRuntime instance;
  final Registry registry;
  KeelStore get db => registry.db;
  static void install() {
    final x = instance = WorkspaceRuntime(Registry(KeelStore.instance!));
    ProjectsStore.workspaceTurn = x.prepare;
    ProjectsStore.workspaceGate = x.gate;
    ContextMcpServer.workspace = x.invoke;
  }

  Future<Binding> binding(Project p) =>
      registry.resolve(p.id, p.workingDirectory);
  String key(String project, String session) =>
      'space_session_${digest(jsonEncode([project, session]))}';
  Future<WorkspaceTools> catalog(Binding b) async {
    final s = b.space!;
    final rev = s.nui
        ? ((await db.get(registry.cacheKey(s)))?['revision'] as String?)
        : null;
    final tools = WorkspaceTools(
      teamRevision: rev,
      store: db,
      workspaceId: s.id,
      projectId: b.project,
      root: b.root,
      teamRoot: rev != null && await Directory(s.source).exists()
          ? s.source
          : null,
      allowNetwork: s.network && b.repo != null,
      expectedRepository: b.repo,
    );
    await tools.load();
    return tools;
  }

  final _sent = <String, String>{};
  Future<({String context, String? blocked, bool requireGate})> prepare(
    Project p,
    String session,
    String provider,
    String execution,
    String instruction,
    bool fresh,
  ) async {
    final b = await binding(p);
    final s = b.space;
    final k = key(p.id, session);
    final prior = await db.get(k);
    if (prior != null &&
        (prior['identity'] != b.identity || prior['space'] != s?.id)) {
      return (
        requireGate: false,
        context: '',
        blocked: 'Workspace changed. Start a new session.',
      );
    }
    if (s == null) {
      if (prior == null)
        await db.put(k, {
          'identity': b.identity,
          'scope': b.scope,
          'space': null,
        });
      return (requireGate: false, context: '', blocked: null);
    }
    if (s.providers.isNotEmpty &&
        !s.providers
            .toLowerCase()
            .split(RegExp(r'[\s,]+'))
            .contains(provider.toLowerCase())) {
      return (
        requireGate: false,
        context: '',
        blocked: '$provider · Provider disabled in ${s.name}',
      );
    }
    final data = await registry.sync(s);
    if (s.nui && data?['revision'] == null) {
      return (
        requireGate: false,
        context: '',
        blocked: 'NUI · Waiting for verified AGENTS.base.md and docs/INDEX.md',
      );
    }
    final tools = await catalog(b);
    final stamp =
        '${b.scope}/${data?['revision']}/${data?['online']}/$provider';
    final send = fresh || _sent['$k/$execution'] != stamp;
    final context = [
      'Workspace ${s.name}. Use mcp__keel-context__workspace for tools (search, describe, run) and logic (focus, isolate, explain, simulate, compare).',
      if (s.nui)
        'NUI ${data!['revision']}. Read using action rules before work. Search docs with action docs. Human approval of branch, files and description before push or PR. Verify CI, reviews and approvals before merge. ${data['online'] == true ? '' : 'Offline. Local work only.'}',
      if (send) ...[
        s.rules,
        s.knowledge,
        if (s.nui) data!['AGENTS.base.md'] as String,
      ],
      for (final tool in tools.search(instruction))
        '${tool.id} — ${tool.description}',
    ].where((v) => v.isNotEmpty).join('\n');
    await db.put(k, {
      'space': s.id,
      'project': b.project,
      'session': session,
      'provider': provider,
      'identity': b.identity,
      'scope': b.scope,
      'revision': data?['revision'],
      'hash': data?['hash_AGENTS.base.md'],
      'prepared': DateTime.now().toUtc().toIso8601String(),
      'offline': data?['online'] == false,
      if (prior?['revision'] == data?['revision'] &&
          prior?['provider'] == provider &&
          prior?['read'] != null)
        'read': prior!['read'],
    });
    _sent['$k/$execution'] = stamp;
    return (requireGate: s.nui, context: context, blocked: null);
  }

  static bool external(String tool, String input) =>
      RegExp(
        r'\b(curl|wget|gh\s+api|xpost|xput|xpatch|xdelete|push|publish|merge|deploy|release|upload|post|patch|put|delete|send|update|create|approve|comment|submit|edit|close|reopen|mutation|write)\b',
        caseSensitive: false,
      ).hasMatch(('$tool $input').replaceAll('_', ' ')) &&
      !{'Read', 'Glob', 'Grep', 'Edit', 'Write', 'MultiEdit'}.contains(tool);
  Future<({bool review, String? blocked})> gate(
    Project p,
    String session,
    String tool,
    String input,
  ) async {
    final b = await binding(p);
    final row = await db.get(key(p.id, session));
    if (row != null && row['scope'] != b.scope) {
      return (review: false, blocked: 'Workspace changed. Refresh session.');
    }
    if (b.space?.nui != true || !external(tool, input))
      return (review: false, blocked: null);
    final source = await registry.sync(b.space!, force: true);
    if (source?['online'] != true ||
        row?['revision'] != source?['revision'] ||
        row?['read'] == null) {
      return (
        review: false,
        blocked: 'NUI · Refresh and read verified rules before publishing.',
      );
    }
    return (review: true, blocked: null);
  }

  Future<Json> invoke(String project, String session, Json args) async {
    final p = ProjectsStore.instance.data.projects
        .where((p) => p.id == project)
        .firstOrNull;
    if (p == null) return {'error': 'Project unavailable'};
    final b = await binding(p);
    final k = key(project, session);
    final row = await db.get(k);
    if (b.space == null || row?['scope'] != b.scope) {
      return {'error': 'Workspace unavailable or changed'};
    }
    return execute(b, args, sessionKey: k, row: row);
  }

  Future<Json> chat(String agent, Json args) async {
    final p = ProjectsStore.instance.data.selectedProject;
    if (p == null) return {'error': 'Select a project'};
    final b = await binding(p);
    if (b.space == null) return {'error': 'Assign a workspace first'};
    final k = 'space_chat_${digest(agent)}';
    final old = await db.get(k);
    if (old != null && old['scope'] != b.scope) {
      return {'error': 'Start a new conversation for this workspace'};
    }
    await db.put(k, {'scope': b.scope});
    return execute(b, args);
  }

  Future<Json> execute(
    Binding b,
    Json args, {
    String? sessionKey,
    Json? row,
  }) async {
    final s = b.space!;
    final action = args['action'] ?? 'search';
    final id = args['id'] as String? ?? '';
    final query = args['query'] as String? ?? '';
    final inputs = jsonDecode(args['inputs'] as String? ?? '{}') as Json;
    final data = await registry.sync(s);
    if (s.nui &&
        (data?['revision'] == null ||
            row != null && row['revision'] != data?['revision'])) {
      return {'error': 'Refresh workspace context'};
    }
    switch (action) {
      case 'rules':
        if (sessionKey != null && row != null && data != null) {
          await db.put(sessionKey, {
            ...row,
            'read': DateTime.now().toUtc().toIso8601String(),
          });
        }
        return {
          'revision': data?['revision'],
          'rules': data?['AGENTS.base.md'] ?? s.rules,
        };
      case 'docs':
        return {
          'matches':
              LineSplitter.split(
                    '${s.knowledge}\n${data?['docs/INDEX.md'] ?? ''}',
                  )
                  .where((v) => v.toLowerCase().contains(query.toLowerCase()))
                  .take(12)
                  .toList(),
        };
      case 'focus':
      case 'isolate':
      case 'simulate':
      case 'compare':
      case 'explain':
        return {
          'map': jsonDecode(
            await queryLogic(
              workspaceId: s.id,
              projectId: b.project,
              root: b.root,
              action: action,
              focus: query,
              inputs: inputs,
            ),
          ),
        };
    }
    final tools = await catalog(b);
    return switch (action) {
      'search' => {'tools': tools.search(query).map((t) => t.brief).toList()},
      'describe' => tools.describe(id) ?? {'error': 'Tool unavailable'},
      'run' => await tools.run(id, inputs),
      _ => {'error': 'Unsupported action'},
    };
  }
}
