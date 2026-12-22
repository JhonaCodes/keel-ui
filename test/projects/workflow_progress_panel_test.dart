import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/resolution_preflight.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/workflow_progress_panel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';

import '../support/offline_services.dart';

final _epoch = DateTime(2026, 8, 24);

void main() {
  LocalDatabase.markUnavailable();
  KeelStore.instance = const FlutterLocalDbStore();

  group('motores propios de un paso', () {
    // A load still in flight would overwrite the project the test seeds.
    setUp(() => ProjectsService.instance.notifier.ready);
    setUp(seedOfflineModelCatalog);

    testWidgets('el menú del paso fija su cadena y el paso la muestra', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final workflow = Workflow(
        id: 'adaptive',
        name: 'adaptive',
        whenToApply: '',
        createdAt: _epoch,
        capabilities: const [
          WorkflowCapability(
            id: 'implementation',
            title: 'Implementar',
            instruction: 'Corregir.',
            role: 'resolver',
          ),
        ],
      );
      final member = AgentProfile(
        id: 'resolver',
        name: 'resolver',
        role: 'resolver',
        systemPrompt: '',
        model: 'sonnet',
        effort: 'medium',
        createdAt: _epoch,
      );
      final project = Project(
        id: 'p',
        name: 'nui-app',
        purpose: '',
        workingDirectory: '/tmp',
        profileIds: [member.id],
        workflowIds: [workflow.id],
        createdAt: _epoch,
      );
      ProjectsService.instance.notifier.updateState(
        ProjectsState(projects: [project], selectedProjectId: project.id),
      );
      Widget panelOf(Project shown) => MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              // The product golden's width: the summary row of the panel
              // overflows 272 px under the test font.
              width: 460,
              child: WorkflowProgressPanel(
                project: shown,
                session: null,
                workflow: workflow,
                members: [member],
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(panelOf(project));

      await tester.tap(find.byTooltip('Opciones del paso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Motores de este paso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar los del miembro'));
      await tester.pumpAndSettle();
      // The step's own chain starts from what it runs on today.
      expect(find.text('Principal'), findsOneWidget);
      await tester.tap(find.text('Agregar motor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sonnet').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Opus').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      final saved = ProjectsService.instance.notifier.data.projects.single;
      expect(saved.workflowNodeEngines['adaptive']?['implementation'], const [
        AgentEngine(
          provider: AgentProvider.claude,
          model: 'sonnet',
          effort: 'medium',
        ),
        AgentEngine(
          provider: AgentProvider.claude,
          model: 'opus',
          effort: 'medium',
        ),
      ]);

      await tester.pumpWidget(panelOf(saved));
      expect(find.text('Sonnet · Normal · Claude'), findsOneWidget);
      expect(find.text('respaldo: Opus · Normal · Claude'), findsOneWidget);
    });
  });

  testWidgets('muestra los agentes y el contexto configurado del workflow', (
    tester,
  ) async {
    await _useTallPanelSurface(tester);
    final workflow = Workflow(
      id: 'nuiapp-tdd',
      name: 'nuiapp-tdd',
      whenToApply: 'Cambios en NUI.',
      createdAt: _epoch,
      policy: const WorkflowPolicy(
        resolutionRole: 'resolver',
        requiredSkillNames: ['flutter-dart-expert'],
        requiredRuleNames: ['nui-rules'],
        requiredKnowledgeBaseNames: ['NUI'],
      ),
    );
    final project = Project(
      id: 'nui',
      name: 'nui-app',
      purpose: '',
      workingDirectory: '/tmp/nui',
      createdAt: _epoch,
      ruleNames: ['project-rules'],
      knowledgeBaseNames: ['NUI Docs'],
    );
    final members = [
      AgentProfile(
        id: 'resolver',
        name: 'flutter-expert',
        role: 'resolver',
        systemPrompt: '',
        model: 'sonnet',
        effort: 'normal',
        createdAt: _epoch,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        // The widgets under test read AppLocalizations; without the
        // delegates `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 272,
            child: WorkflowProgressPanel(
              project: project,
              session: Session(
                id: 's',
                title: 'Nueva sesión',
                createdAt: _epoch,
                isRunning: true,
                resolutionCase: const ResolutionCase(
                  id: 'case',
                  ownerRole: 'resolver',
                  status: ResolutionCaseStatus.active,
                  nodes: [
                    // `plan` is the first node of the four-node template that
                    // replaced triage/impact/implementation in `126d48e`. With
                    // the old id the node matched no capability, so the panel
                    // drew every row as pending and nothing as running.
                    WorkNode(
                      id: 'plan',
                      kind: WorkNodeKind.triage,
                      ownerRole: 'resolver',
                      status: WorkNodeStatus.running,
                    ),
                  ],
                ),
              ),
              workflow: workflow,
              members: members,
            ),
          ),
        ),
      ),
    );

    expect(find.text('0 de 4 pasos'), findsOneWidget);
    expect(find.text('corriendo'), findsOneWidget);
    expect(find.text('Triage y contrato'), findsOneWidget);
    // Each step says who does it and how it is going, in one line.
    expect(find.text('flutter-expert · ahora'), findsOneWidget);
    // Family label: the version is only known once a turn reports it.
    expect(find.textContaining('Sonnet · '), findsWidgets);
    expect(find.text('Skills'), findsOneWidget);
    expect(find.text('flutter-dart-expert'), findsOneWidget);
    expect(find.text('Reglas de esta sesión'), findsOneWidget);
    expect(find.text('nui-rules'), findsOneWidget);
    expect(find.text('project-rules'), findsOneWidget);
    expect(find.text('Conocimiento'), findsOneWidget);
    expect(find.text('NUI'), findsOneWidget);
    expect(find.text('NUI Docs'), findsOneWidget);
  });

  testWidgets('distingue bloqueo y capacidad opcional disponible', (
    tester,
  ) async {
    await _useTallPanelSurface(tester);
    final workflow = Workflow(
      id: 'adaptive',
      name: 'adaptive',
      whenToApply: '',
      createdAt: _epoch,
      capabilities: const [
        WorkflowCapability(
          id: 'implementation',
          title: 'Implementar',
          instruction: 'Corregir.',
          role: 'resolver',
        ),
        WorkflowCapability(
          id: 'audit',
          title: 'Auditar',
          instruction: 'Revisar.',
          role: 'resolver',
          dependencyIds: ['implementation'],
          activation: WorkflowCapabilityActivation.optional,
        ),
      ],
    );
    final project = Project(
      id: 'p',
      name: 'nui-app',
      purpose: '',
      workingDirectory: '/tmp',
      createdAt: _epoch,
    );
    final member = AgentProfile(
      id: 'resolver',
      name: 'resolver',
      role: 'resolver',
      systemPrompt: '',
      model: 'sonnet',
      effort: 'medium',
      createdAt: _epoch,
    );
    await tester.pumpWidget(
      MaterialApp(
        // The widgets under test read AppLocalizations; without the
        // delegates `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 272,
            child: WorkflowProgressPanel(
              project: project,
              session: Session(
                id: 's',
                title: 's',
                createdAt: _epoch,
                resolutionCase: const ResolutionCase(
                  id: 'case',
                  ownerRole: 'resolver',
                  status: ResolutionCaseStatus.blocked,
                  nodes: [
                    WorkNode(
                      id: 'implementation',
                      kind: WorkNodeKind.implementation,
                      ownerRole: 'resolver',
                      ownerProfileId: 'resolver',
                      title: 'Implementar',
                      status: WorkNodeStatus.blocked,
                    ),
                  ],
                ),
              ),
              workflow: workflow,
              members: [member],
            ),
          ),
        ),
      ),
    );
    expect(find.text('resolver · bloqueado'), findsOneWidget);
    expect(find.text('resolver · disponible'), findsOneWidget);
    // Only the optional step that is available offers to be activated.
    expect(find.text('Activar'), findsOneWidget);
  });

  testWidgets('al cerrar marca la capacidad opcional como no requerida', (
    tester,
  ) async {
    await _useTallPanelSurface(tester);
    final workflow = Workflow(
      id: 'adaptive',
      name: 'adaptive',
      whenToApply: '',
      createdAt: _epoch,
      capabilities: const [
        WorkflowCapability(
          id: 'implementation',
          title: 'Implementar',
          instruction: 'Corregir.',
          role: 'resolver',
        ),
        WorkflowCapability(
          id: 'audit',
          title: 'Auditar',
          instruction: 'Revisar.',
          role: 'resolver',
          activation: WorkflowCapabilityActivation.optional,
        ),
      ],
    );
    final project = Project(
      id: 'p',
      name: 'nui-app',
      purpose: '',
      workingDirectory: '/tmp',
      createdAt: _epoch,
    );
    final member = AgentProfile(
      id: 'resolver',
      name: 'resolver',
      role: 'resolver',
      systemPrompt: '',
      model: 'sonnet',
      effort: 'medium',
      createdAt: _epoch,
    );
    await tester.pumpWidget(
      MaterialApp(
        // The widgets under test read AppLocalizations; without the
        // delegates `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 272,
            child: WorkflowProgressPanel(
              project: project,
              session: Session(
                id: 's',
                title: 's',
                createdAt: _epoch,
                resolutionCase: const ResolutionCase(
                  id: 'case',
                  ownerRole: 'resolver',
                  status: ResolutionCaseStatus.completed,
                  nodes: [
                    WorkNode(
                      id: 'implementation',
                      kind: WorkNodeKind.implementation,
                      ownerRole: 'resolver',
                      ownerProfileId: 'resolver',
                      title: 'Implementar',
                      status: WorkNodeStatus.done,
                    ),
                  ],
                ),
              ),
              workflow: workflow,
              members: [member],
            ),
          ),
        ),
      ),
    );
    expect(find.text('resolver · listo'), findsOneWidget);
    expect(find.text('resolver · no requerido'), findsOneWidget);
    expect(find.text('Activar'), findsNothing);
  });

  testWidgets('muestra contexto faltante y bloqueo persistido del preflight', (
    tester,
  ) async {
    await _useTallPanelSurface(tester);
    final workflow = Workflow(
      id: 'blocked',
      name: 'workflow-bloqueado',
      whenToApply: '',
      createdAt: _epoch,
      policy: const WorkflowPolicy(
        resolutionRole: 'resolver',
        requiredSkillNames: ['skill-ausente'],
        requiredRuleNames: ['regla-ausente'],
        requiredKnowledgeBaseNames: ['docs-ausentes'],
      ),
    );
    final project = Project(
      id: 'p',
      name: 'nui-app',
      purpose: '',
      workingDirectory: '/tmp',
      createdAt: _epoch,
    );
    await tester.pumpWidget(
      MaterialApp(
        // The widgets under test read AppLocalizations; without the
        // delegates `AppLocalizations.of` returns null and build throws.
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 272,
            child: WorkflowProgressPanel(
              project: project,
              session: Session(
                id: 's',
                title: 's',
                createdAt: _epoch,
                resolutionCase: const ResolutionCase(
                  id: 'case',
                  ownerRole: 'resolver',
                  status: ResolutionCaseStatus.blocked,
                  preflight: ResolutionPreflight(
                    performed: true,
                    missingSkills: ['skill-ausente'],
                    missingRules: ['regla-ausente'],
                    missingKnowledge: ['docs-ausentes'],
                  ),
                ),
              ),
              workflow: workflow,
              members: const [],
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('Preflight bloqueado:'), findsOneWidget);
    expect(find.text('skill-ausente'), findsOneWidget);
    expect(find.text('regla-ausente'), findsOneWidget);
    expect(find.text('docs-ausentes'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsNWidgets(3));
  });
}

Future<void> _useTallPanelSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(320, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}
