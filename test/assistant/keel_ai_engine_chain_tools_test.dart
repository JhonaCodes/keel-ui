import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:dart_mcp/server.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/catalog_shape/catalog_shape.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/workflows/viewmodel/workflows_viewmodel.dart';

/// Keel AI's own copy of the catalog tools takes engine chains with the same
/// meaning keel-core gives them: a list replaces, `[]` clears, an omitted
/// field keeps (or inherits, for a project member).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  final now = DateTime(2026, 12, 17);
  const openRouter = AgentEngine(
    provider: AgentProvider.openRouter,
    model: 'vendor/model',
    effort: 'high',
  );
  final workflow = Workflow(
    id: 'workflow',
    name: 'fix',
    whenToApply: '',
    createdAt: now,
    capabilities: const [
      WorkflowCapability(
        id: 'implementation',
        title: 'Implementar',
        instruction: 'Implementar.',
        role: 'implementador',
      ),
    ],
  );
  final dev = AgentProfile(
    id: 'profile-dev',
    name: 'keel-dev',
    role: 'implementador',
    systemPrompt: '',
    model: 'sonnet',
    effort: 'high',
    fallbackEngines: const [openRouter],
    createdAt: now,
  );

  Future<({bool ok, String message})> call(
    String tool,
    Map<String, Object?> arguments,
  ) async {
    final result = await dispatchKeelAiTool(
      'keel-ai',
      CallToolRequest(name: tool, arguments: arguments),
    );
    final payload =
        jsonDecode((result.content.single as TextContent).text)
            as Map<String, Object?>;
    return (ok: payload['ok'] as bool, message: payload['message'] as String);
  }

  AgentProfile? profileNamed(String name) => AgentProfilesService
      .instance
      .notifier
      .data
      .profiles
      .where((profile) => profile.name == name)
      .firstOrNull;

  Project project() => ProjectsService.instance.notifier.data.projects.single;

  setUp(() async {
    // The persisted load ends in an updateState that would overwrite the
    // seed, so it has to finish first.
    await awaitCatalogsReady();
    WorkflowsService.instance.notifier.updateState(
      WorkflowsState(workflows: [workflow]),
    );
    AgentProfilesService.instance.notifier.updateState(
      AgentProfilesState(profiles: [dev]),
    );
    ProjectsService.instance.notifier.updateState(
      ProjectsState(
        projects: [
          Project(
            id: 'project',
            name: 'keel-ui',
            purpose: '',
            workingDirectory: '/tmp/keel-ui',
            profileIds: [dev.id],
            workflowIds: [workflow.id],
            workflowNodeAssignments: {
              'workflow': {'implementation': dev.id},
            },
            createdAt: now,
          ),
        ],
        selectedProjectId: 'project',
      ),
    );
  });

  group('create_or_update_agent.fallback_engines', () {
    test('crea el agente con su cadena y completa modelo y esfuerzo', () async {
      final result = await call('create_or_update_agent', {
        'handle': 'chain-agent',
        'fallback_engines': [
          {'provider': 'openrouter', 'model': 'vendor/model', 'effort': 'high'},
          {'provider': 'claude'},
        ],
      });

      expect(result.ok, isTrue, reason: result.message);
      expect(profileNamed('chain-agent')?.fallbackEngines, [
        openRouter,
        AgentEngine(
          provider: AgentProvider.claude,
          model: defaultModelFor(AgentProvider.claude),
          effort: kDefaultEffortAlias,
        ),
      ]);
    });

    test('omitido conserva la cadena y [] la quita', () async {
      final kept = await call('create_or_update_agent', {
        'handle': 'keel-dev',
        'role': 'implementador senior',
      });
      expect(kept.ok, isTrue, reason: kept.message);
      expect(profileNamed('keel-dev')?.fallbackEngines, [openRouter]);

      final cleared = await call('create_or_update_agent', {
        'handle': 'keel-dev',
        'fallback_engines': <Object?>[],
      });
      expect(cleared.ok, isTrue, reason: cleared.message);
      expect(profileNamed('keel-dev')?.fallbackEngines, isEmpty);
    });

    test('un proveedor desconocido falla nombrándolo y no escribe', () async {
      final result = await call('create_or_update_agent', {
        'handle': 'keel-dev',
        'fallback_engines': [
          {'provider': 'nope'},
        ],
      });

      expect(result.ok, isFalse);
      expect(result.message, contains('"nope"'));
      expect(profileNamed('keel-dev')?.fallbackEngines, [openRouter]);
    });
  });

  group('update_project', () {
    test(
      'member_engines.fallbacks: una lista reemplaza, omitido la '
      'conserva, [] deja sin respaldo y clear vuelve a los del agente',
      () async {
        const opus = AgentEngine(
          provider: AgentProvider.claude,
          model: 'opus',
          effort: kDefaultEffortAlias,
        );
        final own = await call('update_project', {
          'name': 'keel-ui',
          'member_engines': [
            {
              'handle': 'keel-dev',
              'fallbacks': [
                {'provider': 'claude', 'model': 'opus'},
              ],
            },
          ],
        });
        expect(own.ok, isTrue, reason: own.message);
        expect(project().memberTuning[dev.id]?.fallbackEngines, [opus]);

        final kept = await call('update_project', {
          'name': 'keel-ui',
          'member_engines': [
            {'handle': 'keel-dev', 'effort': 'low'},
          ],
        });
        expect(kept.ok, isTrue, reason: kept.message);
        expect(project().memberTuning[dev.id]?.effort, 'low');
        expect(project().memberTuning[dev.id]?.fallbackEngines, [opus]);

        final none = await call('update_project', {
          'name': 'keel-ui',
          'member_engines': [
            {'handle': 'keel-dev', 'fallbacks': <Object?>[]},
          ],
        });
        expect(none.ok, isTrue, reason: none.message);
        expect(project().memberTuning[dev.id]?.fallbackEngines, isEmpty);
        expect(project().engineChain(dev), hasLength(1));

        final cleared = await call('update_project', {
          'name': 'keel-ui',
          'member_engines': [
            {'handle': 'keel-dev', 'clear': true},
          ],
        });
        expect(cleared.ok, isTrue, reason: cleared.message);
        expect(project().memberTuning[dev.id], isNull);
        expect(project().engineChain(dev), hasLength(2));
      },
    );

    test('node_assignments con solo engines fija la cadena del paso sin '
        'tocar su agente, y [] la quita', () async {
      final set = await call('update_project', {
        'name': 'keel-ui',
        'node_assignments': [
          {
            'workflow': 'fix',
            'node_id': 'implementation',
            'engines': [
              {
                'provider': 'openrouter',
                'model': 'vendor/model',
                'effort': 'high',
              },
              {'provider': 'claude', 'model': 'opus', 'effort': 'max'},
            ],
          },
        ],
      });
      expect(set.ok, isTrue, reason: set.message);
      expect(set.message, isNot(contains('(')), reason: set.message);
      expect(project().workflowNodeEngines['workflow']?['implementation'], [
        openRouter,
        const AgentEngine(
          provider: AgentProvider.claude,
          model: 'opus',
          effort: 'max',
        ),
      ]);
      expect(project().assignedProfileId('workflow', 'implementation'), dev.id);

      final removed = await call('update_project', {
        'name': 'keel-ui',
        'node_assignments': [
          {
            'workflow': 'fix',
            'node_id': 'implementation',
            'engines': <Object?>[],
          },
        ],
      });
      expect(removed.ok, isTrue, reason: removed.message);
      expect(project().workflowNodeEngines, isEmpty);
      expect(project().assignedProfileId('workflow', 'implementation'), dev.id);
    });
  });
}
