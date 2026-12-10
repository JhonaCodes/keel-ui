import 'package:path/path.dart' as p;

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_tool_activity.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/test_run/test_case_status.dart';
import 'package:keel_core/modules/agents/model/test_run/test_run.dart';
import 'package:keel_core/modules/projects/model/migration_coverage.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/resolution_finding.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/turn_outcome_report.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_core/shared/shared.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/model/counterfactual_entry.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence_kind.dart';
import 'package:keel_ui/src/modules/agents/model/verification_check.dart';
import 'package:keel_ui/src/modules/agents/model/verification_status.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_blocker.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_chip.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_factor.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_item.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_kpi.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_touch.dart';
import 'package:keel_ui/src/modules/projects/model/closing/session_closing_summary.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';

/// Arma la tarjeta de cierre de una sesión que terminó, con lo que la
/// sesión dejó escrito. Puro: no lee el disco ni la red, y lo que no
/// encuentra no lo inventa.
///
/// Cuándo hay tarjeta: la sesión no corre y su caso terminó. Verde si cerró
/// con PR o con la revisión en GO; roja si terminó en NO-GO, con el caso
/// bloqueado o con la sesión fallida.
class SessionClosingReader {
  final _activity = ThreadActivityReader();

  static const _maxItems = 5;
  static const _maxBlockers = 4;
  static const _maxKpis = 4;
  static const _maxBehaviours = 5;
  static const _maxChips = 10;
  static const _maxDocuments = 6;

  static final _ticketKey = RegExp(r'\b[A-Z][A-Z0-9]{1,9}-\d+\b');
  static final _linearIssue = RegExp(
    r'https?://linear\.app/[^/\s]+/issue/([A-Z][A-Z0-9]*-\d+)',
  );
  static final _githubIssue = RegExp(
    r'https?://github\.com/[^/\s]+/[^/\s]+/issues/(\d+)',
  );
  static final _fence = RegExp(r'```([\w-]+)[^\n]*\n([\s\S]*?)\n?```');
  static final _bullet = RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+');
  static final _mark = RegExp(
    r'^\s*(?:[-*]\s+)?(?:(✓|✔|☑|\[x\])|(✗|✘|×|❌|\[ \])|(○|◌|⏳))\s*(.+)$',
  );
  static final _todo = RegExp(
    r'^\s*(?:→|->|qué hacer:?|que hacer:?|fix:?|to do:?|siguiente:?)\s*',
    caseSensitive: false,
  );
  static final _whySeparator = RegExp(r'\s+[—–]\s+|\s+(?=porque\s|because\s)');
  static final _scopeIssue = RegExp(
    r'fuera de(l)? (alcance|ticket)|out of scope|no lo pide el ticket',
    caseSensitive: false,
  );
  static final _fileToken = RegExp(r'[\w./-]+\.[A-Za-z][A-Za-z0-9]{0,5}\b');
  static final _testPath = RegExp(
    r'(^|/)(test|tests|__tests__|spec|integration_test)/|_test\.|\.test\.|\.spec\.',
  );
  static final _docPath = RegExp(r'(^|/)TASKS/|(^|/)docs/.*\.md$');
  static final _deviceCheck = RegExp(
    r'dispositivo|device|e2e|pixel|emulador|emulator|simulador|simulator|iphone',
    caseSensitive: false,
  );
  static final _leadingNumber = RegExp(r'^([\d.,/%]+)\s*(.*)$');

  /// La tarjeta de [session], o null si no terminó (o terminó sin PR ni
  /// veredicto: no hay nada que cerrar).
  SessionClosingSummary? summaryOf({
    required Session session,
    required Project project,
    required Workflow? workflow,
    required List<AgentProfile> members,
    required SessionTimeline timeline,
    required int durationMs,
  }) {
    final resolution = session.resolutionCase;
    if (session.isRunning || resolution == null) return null;
    final verdictSteps = [
      for (final step in timeline.steps)
        if (step.verdict != null) step,
    ];
    final lastVerdict = verdictSteps.lastOrNull?.verdict;
    final pullRequest = _pullRequestOf(session.messages);
    final isBlocked =
        resolution.status == ResolutionCaseStatus.blocked ||
        session.status == SessionStatus.failed ||
        lastVerdict?.go == false;
    final isReady =
        resolution.status == ResolutionCaseStatus.completed &&
        (pullRequest != null || (lastVerdict?.go ?? false));
    final tone = switch ((isBlocked, isReady)) {
      (true, _) => SessionClosingTone.blocked,
      (false, true) => SessionClosingTone.ready,
      (false, false) => null,
    };
    if (tone == null) return null;

    final assistantMessages = [
      for (final message in session.messages)
        if (message.role == ChatRole.assistant) message,
    ];
    final fences = _fencesOf(assistantMessages);
    final checks = <VerificationCheck>[
      for (final body
          in fences[ReportFenceKind.verification] ?? const <String>[])
        ...body.toVerificationChecks(),
    ];
    final mutations =
        (fences[ReportFenceKind.counterfactuals] ?? const <String>[]).lastOrNull
            ?.toCounterfactuals() ??
        const <CounterfactualEntry>[];
    final runs = _latestRunsOf(timeline);
    final reports = _reportsOf(timeline);
    final isRed = tone == SessionClosingTone.blocked;
    final allRows = [for (final step in timeline.steps) ...step.toolRows];
    final impact = _activity.impactOf(
      rows: allRows,
      changes: timeline.fileChanges,
    );
    final factors = _factorsOf(
      timeline: timeline,
      runs: runs,
      resolution: resolution,
      fences: fences,
      lastVerdict: lastVerdict,
      mutations: mutations,
      checks: checks,
    );

    return SessionClosingSummary(
      tone: tone,
      title: _titleOf(session),
      isNoGo: lastVerdict?.go == false,
      projectName: project.name,
      workflowName: workflow?.name ?? '',
      agentCount: {
        for (final message in assistantMessages) ?message.authorProfileId,
      }.length,
      durationMs: durationMs,
      pullRequest: pullRequest,
      stoppedAt: isRed ? _stoppedAtOf(resolution, timeline, verdictSteps) : '',
      retryNodeId: isRed ? _retryNodeOf(resolution) : null,
      confidence: factors.isEmpty
          ? null
          : (factors.fold(0.0, (sum, factor) => sum + factor.score) /
                    factors.length *
                    100)
                .round(),
      factors: factors,
      done: _doneOf(reports),
      notDone: _notDoneOf(
        reports: reports,
        lastVerdict: lastVerdict,
        checks: checks,
        isRed: isRed,
        hasPullRequest: pullRequest != null,
      ),
      blockers: isRed ? _blockersOf(reports, runs, resolution) : const [],
      kpis: _kpisOf(runs, mutations, checks),
      testedBehaviours: _behavioursOf(runs, checks),
      impact: impact,
      touch: _touchOf(timeline, reports, verdictSteps),
      agents: _agentsOf(timeline, session),
      skills: _skillsOf(allRows, workflow, members),
      rules: [
        for (final rule in {
          ...project.ruleNames,
          for (final member in members) ...member.rules,
        }.take(_maxChips))
          ClosingChip(kind: ClosingChipKind.rule, label: rule),
      ],
      documents: _documentsOf(allRows, project, members, session),
      tools: _toolsOf(timeline),
    );
  }

  ({int number, String url})? _pullRequestOf(List<ChatMessage> messages) {
    for (final message in messages.reversed) {
      if (lastPullRequestIn(message.text) case final pr?) return pr;
    }
    return null;
  }

  String _titleOf(Session session) =>
      _ticketKey.firstMatch(session.title)?.group(0) ??
      _ticketKey.firstMatch(session.request)?.group(0) ??
      session.title;

  /// Los bloques cercados de reporte de los mensajes, por tipo, en orden.
  Map<ReportFenceKind, List<String>> _fencesOf(List<ChatMessage> messages) {
    final found = <ReportFenceKind, List<String>>{};
    for (final message in messages) {
      for (final match in _fence.allMatches(message.text)) {
        final kind = ReportFenceKind.fromFence(match.group(1) ?? '');
        if (kind == null) continue;
        found.putIfAbsent(kind, () => []).add(match.group(2) ?? '');
      }
    }
    return found;
  }

  /// De cada comando de tests, su última corrida terminada.
  List<TestRun> _latestRunsOf(SessionTimeline timeline) {
    final byCommand = <String, TestRun>{};
    for (final step in timeline.steps) {
      for (final row in step.toolRows) {
        final run = row.call.testRun;
        if (run == null || run.isRunning) continue;
        byCommand
          ..remove(run.command)
          ..[run.command] = run;
      }
    }
    return byCommand.values.toList();
  }

  /// El último cierre `keel-outcome` de cada paso, con su paso.
  List<({ThreadStep step, TurnOutcomeReport report})> _reportsOf(
    SessionTimeline timeline,
  ) => [
    for (final step in timeline.steps)
      if (step.messages.reversed
              .where((message) => message.role == ChatRole.assistant)
              .map((message) => parseKeelOutcome(message.text))
              .nonNulls
              .firstOrNull
          case final report?)
        (step: step, report: report),
  ];

  String _stoppedAtOf(
    ResolutionCase resolution,
    SessionTimeline timeline,
    List<ThreadStep> verdictSteps,
  ) {
    final blockedNode = resolution.nodes
        .where((node) => node.status == WorkNodeStatus.blocked)
        .firstOrNull;
    if (blockedNode != null) {
      return timeline.steps
              .where((step) => step.workNodeId == blockedNode.id)
              .lastOrNull
              ?.title ??
          blockedNode.title;
    }
    return verdictSteps
            .where((step) => step.verdict?.go == false)
            .lastOrNull
            ?.title ??
        '';
  }

  String? _retryNodeOf(ResolutionCase resolution) =>
      resolution.nodes
          .where((node) => node.kind == WorkNodeKind.implementation)
          .lastOrNull
          ?.id ??
      resolution.nodes
          .where((node) => node.status == WorkNodeStatus.blocked)
          .firstOrNull
          ?.id;

  List<ClosingFactor> _factorsOf({
    required SessionTimeline timeline,
    required List<TestRun> runs,
    required ResolutionCase resolution,
    required Map<ReportFenceKind, List<String>> fences,
    required StepVerdict? lastVerdict,
    required List<CounterfactualEntry> mutations,
    required List<VerificationCheck> checks,
  }) {
    final passed = runs.fold(0, (sum, run) => sum + run.passedCount);
    final ran = runs.fold(
      0,
      (sum, run) => sum + run.passedCount + run.failedCount,
    );
    final coverage = [
      for (final item in switch (resolution.coverage) {
        [] => [
          for (final body
              in fences[ReportFenceKind.coverage] ?? const <String>[])
            ...body.toCoverageItems(),
        ],
        final declared => declared,
      })
        if (item.status != MigrationCoverageStatus.notApplicable) item,
    ];
    final covered = coverage
        .where((item) => item.status == MigrationCoverageStatus.satisfied)
        .length;
    final caught = mutations.where((entry) => entry.isCaught).length;
    final device = [
      for (final check in checks)
        if (_deviceCheck.hasMatch('${check.label} ${check.command}')) check,
    ];
    final deviceOk =
        device.isNotEmpty &&
        device.every((check) => check.status == VerificationStatus.ok);
    return [
      if (timeline.fileChanges.isNotEmpty || runs.isNotEmpty)
        ClosingFactor(
          kind: ClosingFactorKind.tests,
          score: ran == 0 ? 0 : passed / ran,
          hit: passed,
          total: ran,
          isTested: ran > 0,
        ),
      if (coverage.isNotEmpty)
        ClosingFactor(
          kind: ClosingFactorKind.coverage,
          score: covered / coverage.length,
          hit: covered,
          total: coverage.length,
        ),
      if (lastVerdict != null)
        ClosingFactor(
          kind: ClosingFactorKind.audit,
          score: lastVerdict.go ? 1 : 0,
          hit: lastVerdict.go ? 1 : 0,
          total: 1,
        ),
      if (mutations.isNotEmpty)
        ClosingFactor(
          kind: ClosingFactorKind.mutations,
          score: caught / mutations.length,
          hit: caught,
          total: mutations.length,
        ),
      if (device.isNotEmpty)
        ClosingFactor(
          kind: ClosingFactorKind.device,
          score: deviceOk ? 1 : 0,
          hit: deviceOk ? 1 : 0,
          total: 1,
          isTested: deviceOk,
        ),
    ];
  }

  /// Lo que los cierres de trabajo (sin veredicto) dicen que se hizo.
  List<ClosingItem> _doneOf(
    List<({ThreadStep step, TurnOutcomeReport report})> reports,
  ) => [
    for (final (step: _, :report) in reports)
      if (report.verdict == null && report.status == TurnOutcomeStatus.done)
        for (final item in _itemsOf(report.summary))
          if (item.mark == ClosingMark.done) item,
  ].take(_maxItems).toList();

  List<ClosingItem> _notDoneOf({
    required List<({ThreadStep step, TurnOutcomeReport report})> reports,
    required StepVerdict? lastVerdict,
    required List<VerificationCheck> checks,
    required bool isRed,
    required bool hasPullRequest,
  }) {
    final items = <ClosingItem>[
      if (isRed && !hasPullRequest)
        ClosingItem(
          mark: ClosingMark.failed,
          text: '',
          kind: lastVerdict?.go == false
              ? ClosingItemKind.deliveryAfterNoGo
              : ClosingItemKind.deliveryAfterBlock,
        ),
      for (final (step: _, :report) in reports)
        if (report.verdict == null)
          for (final item in _itemsOf(report.summary))
            if (item.mark != ClosingMark.done) item,
      for (final check in checks)
        if (check.status
            case VerificationStatus.pending || VerificationStatus.notDone)
          ClosingItem(
            mark: check.status == VerificationStatus.pending
                ? ClosingMark.pending
                : ClosingMark.skipped,
            text: check.label,
            why: check.result,
          ),
      if (!isRed)
        for (final check in lastVerdict?.checks ?? const <VerdictCheck>[])
          if (check.state == VerdictCheckState.pending)
            ClosingItem(mark: ClosingMark.pending, text: check.label),
    ];
    return items.take(_maxItems).toList();
  }

  /// Las líneas de un resumen como ítems: con su marca (✓ ✗ ○, sin marca es
  /// hecho) y partidas en qué y por qué («… — porque …»).
  List<ClosingItem> _itemsOf(String summary) => [
    for (final raw in summary.split('\n'))
      if (raw.trim() case final line
          when line.isNotEmpty &&
              !line.startsWith('#') &&
              !line.endsWith(':') &&
              !_todo.hasMatch(line))
        ..._pointsOf(_itemOf(line)),
  ];

  /// Un párrafo largo sin por qué se parte en puntos, una oración cada uno;
  /// en cada oración lo que va antes de «: » es el qué y lo de después, el
  /// por qué. Un ítem corto o que ya trae su por qué queda como está.
  List<ClosingItem> _pointsOf(ClosingItem item) {
    if (item.why.isNotEmpty || item.text.length < _paragraphLength) {
      return [item];
    }
    return [
      for (final sentence in item.text.split(_sentenceEnd))
        if (sentence.trim() case final point when point.isNotEmpty)
          switch (point.indexOf(': ')) {
            final colon when colon > 0 && colon < _whatMaxLength => ClosingItem(
              mark: item.mark,
              text: point.substring(0, colon).trim(),
              why: point.substring(colon + 2).trim(),
            ),
            _ => ClosingItem(mark: item.mark, text: point),
          },
    ];
  }

  static const _paragraphLength = 160;
  static const _whatMaxLength = 70;

  /// Fin de oración: punto seguido de espacio y mayúscula, número o símbolo
  /// de código; no parte «order_form.dart» ni «v4.1».
  static final _sentenceEnd = RegExp(r'(?<=[.;])\s+(?=[A-ZÁÉÍÓÚÑ0-9(«"`_])');

  ClosingItem _itemOf(String line) {
    final match = _mark.firstMatch(line);
    final mark = switch ((match?.group(1), match?.group(2), match?.group(3))) {
      (final String _, _, _) => ClosingMark.done,
      (null, final String _, _) => ClosingMark.failed,
      (null, null, final String _) => ClosingMark.pending,
      _ => ClosingMark.done,
    };
    final text = (match?.group(4) ?? line).replaceFirst(_bullet, '').trim();
    final parts = text.split(_whySeparator);
    return ClosingItem(
      mark: mark,
      text: parts.first.trim(),
      why: parts.skip(1).join(' ').trim(),
    );
  }

  /// Qué frenó la sesión: las líneas ✗ del NO-GO (con el por qué y el «→
  /// qué hacer» que les siguen), los cierres bloqueados, los hallazgos sin
  /// resolver y los tests que fallan.
  List<ClosingBlocker> _blockersOf(
    List<({ThreadStep step, TurnOutcomeReport report})> reports,
    List<TestRun> runs,
    ResolutionCase resolution,
  ) {
    final blockers = <ClosingBlocker>[];
    for (final (step: _, :report) in reports) {
      final failed =
          report.verdict == TurnVerdict.noGo ||
          report.status == TurnOutcomeStatus.blocked ||
          report.status == TurnOutcomeStatus.failed;
      if (!failed) continue;
      blockers.addAll(_reportedBlockersOf(report));
    }
    for (final finding in resolution.findings) {
      if (finding.status == ResolutionFindingStatus.resolved) continue;
      final lines = finding.evidence.summary.trim().split('\n');
      blockers.add(
        ClosingBlocker(
          kind: ClosingBlockerKind.reported,
          title: lines.first.trim(),
          where:
              resolution.nodes
                  .where((node) => node.id == finding.affectedNodeId)
                  .firstOrNull
                  ?.title ??
              '',
          why: lines.skip(1).join(' ').trim(),
        ),
      );
    }
    final failedTests = [
      for (final run in runs)
        for (final test in run.tests)
          if (test.status == TestCaseStatus.failed) test,
    ];
    final failedCount = runs.fold(0, (sum, run) => sum + run.failedCount);
    if (failedCount > 0) {
      blockers.add(
        ClosingBlocker(
          kind: ClosingBlockerKind.failedTests,
          count: failedCount,
          where: [
            for (final test in failedTests.take(3))
              test.line == null
                  ? p.basename(test.file)
                  : '${p.basename(test.file)}:${test.line}',
          ].join(', '),
          why: failedTests.firstOrNull?.error.split('\n').first.trim() ?? '',
        ),
      );
    }
    return blockers.take(_maxBlockers).toList();
  }

  /// Las líneas ✗ de un cierre como bloqueos; la prosa que les sigue es el
  /// por qué y una línea «→ …» es qué hacer. Un cierre bloqueado sin líneas
  /// marcadas es un bloqueo con su resumen y su pregunta.
  List<ClosingBlocker> _reportedBlockersOf(TurnOutcomeReport report) {
    final blockers = <ClosingBlocker>[];
    for (final raw in report.summary.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final match = _mark.firstMatch(line);
      if (match != null) {
        if (match.group(2) == null) continue;
        final text = match.group(4)?.trim() ?? '';
        final parts = text.split(_whySeparator);
        blockers.add(
          ClosingBlocker(
            kind: ClosingBlockerKind.reported,
            title: parts.first.trim(),
            why: parts.skip(1).join(' ').trim(),
          ),
        );
        continue;
      }
      final last = blockers.lastOrNull;
      if (last == null) continue;
      blockers[blockers.length - 1] = switch (_todo.hasMatch(line)) {
        true when last.todo.isEmpty => last.copyWith(
          todo: line.replaceFirst(_todo, ''),
        ),
        false when last.why.isEmpty => last.copyWith(
          why: line.replaceFirst(_bullet, ''),
        ),
        _ => last,
      };
    }
    if (blockers.isNotEmpty || report.verdict == TurnVerdict.noGo) {
      return blockers;
    }
    final lines = report.summary.trim().split('\n');
    return [
      ClosingBlocker(
        kind: ClosingBlockerKind.reported,
        title: lines.first.replaceFirst(_bullet, '').trim(),
        why: lines.skip(1).join(' ').trim(),
        todo: report.question.trim(),
      ),
    ];
  }

  List<ClosingKpi> _kpisOf(
    List<TestRun> runs,
    List<CounterfactualEntry> mutations,
    List<VerificationCheck> checks,
  ) {
    final caught = mutations.where((entry) => entry.isCaught).length;
    return [
      for (final run in runs)
        switch (run.failedCount) {
          > 0 => ClosingKpi(
            kind: ClosingKpiKind.testsFailing,
            value: '${run.failedCount}',
            total: run.knownTotal,
            label: run.targetLabel,
            isGood: false,
          ),
          _ => ClosingKpi(
            kind: ClosingKpiKind.testsPassing,
            value: '${run.passedCount}',
            label: run.targetLabel,
          ),
        },
      if (mutations.isNotEmpty)
        ClosingKpi(
          kind: ClosingKpiKind.mutations,
          value: '$caught/${mutations.length}',
          isGood: caught == mutations.length,
        ),
      for (final check in checks)
        for (final metric in check.metrics)
          if (_leadingNumber.firstMatch(metric.trim()) case final match?)
            ClosingKpi(
              kind: ClosingKpiKind.metric,
              value: match.group(1) ?? '',
              label: [
                match.group(2) ?? '',
                check.label,
              ].where((part) => part.isNotEmpty).join(' · '),
              isGood: check.status == VerificationStatus.ok,
            ),
    ].take(_maxKpis).toList();
  }

  List<String> _behavioursOf(
    List<TestRun> runs,
    List<VerificationCheck> checks,
  ) {
    final names = {
      for (final run in runs)
        for (final test in run.tests)
          if (test.status == TestCaseStatus.passed) test.name.trim(),
    };
    if (names.isNotEmpty) return names.take(_maxBehaviours).toList();
    return [
      for (final check in checks)
        if (check.status == VerificationStatus.ok) check.label,
    ].take(_maxBehaviours).toList();
  }

  ClosingTouch _touchOf(
    SessionTimeline timeline,
    List<({ThreadStep step, TurnOutcomeReport report})> reports,
    List<ThreadStep> verdictSteps,
  ) {
    final changes = timeline.fileChanges;
    final tests = changes
        .where((change) => _testPath.hasMatch(change.path))
        .length;
    final changedNames = {
      for (final change in changes) p.basename(change.path),
    };
    final scopeLines = [
      for (final (step: _, :report) in reports)
        ...report.summary.split('\n').where(_scopeIssue.hasMatch),
      for (final step in verdictSteps)
        for (final check in step.verdict?.checks ?? const <VerdictCheck>[])
          if (_scopeIssue.hasMatch(check.label)) check.label,
    ];
    return ClosingTouch(
      productionFiles: changes.length - tests,
      testFiles: tests,
      added: changes.fold(0, (sum, change) => sum + change.added),
      removed: changes.fold(0, (sum, change) => sum + change.removed),
      outOfScope: {
        for (final line in scopeLines)
          for (final token in _fileToken.allMatches(line))
            if (changedNames.contains(p.basename(token.group(0) ?? '')))
              p.basename(token.group(0) ?? ''),
      }.toList(),
    );
  }

  /// Los miembros que hablaron, con su veredicto, o cuánto trabajaron, o su
  /// rol; y los subagentes juntos.
  List<ClosingChip> _agentsOf(SessionTimeline timeline, Session session) {
    final spoke = {
      for (final message in session.messages)
        if (message.role == ChatRole.assistant) ?message.authorProfileId,
    };
    final verdictOf = <String, bool>{
      for (final step in timeline.steps)
        if ((step.owner?.profileId, step.verdict?.go) case (
          final String owner,
          final bool go,
        ))
          owner: go,
    };
    final durationOf = {
      for (final row in timeline.usage)
        if (!row.isSubagents) row.profileId: row.durationMs,
    };
    final types = {
      for (final subagent in session.subagents)
        if (subagent.agentType.trim().isNotEmpty) subagent.agentType.trim(),
    };
    return [
      for (final badge in timeline.crew)
        if (spoke.contains(badge.profileId))
          ClosingChip(
            kind: ClosingChipKind.agent,
            label: badge.name,
            detail: switch ((
              verdictOf[badge.profileId],
              durationOf[badge.profileId],
            )) {
              (true, _) => 'GO',
              (false, _) => 'NO-GO',
              (null, final int ms) when ms > 0 => '',
              (null, _) => badge.role,
            },
            durationMs: verdictOf.containsKey(badge.profileId)
                ? 0
                : durationOf[badge.profileId] ?? 0,
          ),
      if (session.subagents.isNotEmpty)
        ClosingChip(
          kind: ClosingChipKind.subagents,
          label: '',
          count: session.subagents.length,
          detail: types.take(2).join(' · '),
        ),
    ];
  }

  List<ClosingChip> _skillsOf(
    List<ThreadToolRow> rows,
    Workflow? workflow,
    List<AgentProfile> members,
  ) => [
    for (final skill in {
      for (final row in rows)
        if (row.category == ThreadToolCategory.skill &&
            row.call.target.trim().isNotEmpty)
          row.call.target.trim(),
      ...?workflow?.skillNames,
      for (final member in members) ...member.skills,
    }.take(_maxChips))
      ClosingChip(kind: ClosingChipKind.skill, label: skill),
  ];

  /// Lo que se leyó de TASKS/ y docs/, las bases de saber y el ticket.
  List<ClosingChip> _documentsOf(
    List<ThreadToolRow> rows,
    Project project,
    List<AgentProfile> members,
    Session session,
  ) {
    final root = project.workingDirectory.trim();
    final read = {
      for (final row in rows)
        if (row.call.kind == AgentToolKind.read &&
            _docPath.hasMatch(row.call.target))
          root.isNotEmpty && p.isWithin(root, row.call.target)
              ? p.relative(row.call.target, from: root)
              : row.call.target,
    };
    final knowledge = {
      ...project.knowledgeBaseNames,
      for (final member in members) ...member.knowledgeBaseNames,
    };
    final requestText = [
      session.request,
      for (final message in session.messages)
        if (message.role == ChatRole.user) message.text,
    ].join('\n');
    final linear = {
      for (final match in _linearIssue.allMatches(requestText)) ?match.group(1),
    };
    final github = {
      for (final match in _githubIssue.allMatches(requestText)) ?match.group(1),
    };
    return [
      for (final path in read.take(_maxDocuments))
        ClosingChip(kind: ClosingChipKind.document, label: path),
      for (final base in knowledge)
        ClosingChip(kind: ClosingChipKind.knowledge, label: base),
      for (final key in linear)
        ClosingChip(kind: ClosingChipKind.ticket, label: key, detail: 'Linear'),
      for (final number in github)
        ClosingChip(
          kind: ClosingChipKind.ticket,
          label: '#$number',
          detail: 'GitHub',
        ),
    ];
  }

  List<ClosingChip> _toolsOf(SessionTimeline timeline) => [
    for (final total in timeline.toolTotals)
      if (switch (total.category) {
            ThreadToolCategory.internal => ClosingChipKind.tool,
            ThreadToolCategory.mcp => ClosingChipKind.mcpTool,
            ThreadToolCategory.keel => ClosingChipKind.keelTool,
            ThreadToolCategory.skill => null,
          }
          case final kind?)
        ClosingChip(kind: kind, label: total.key, count: total.count),
  ].take(_maxChips).toList();
}
