import 'dart:async';
import 'package:keel_core/core/store/keel_store.dart';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';
import 'package:keel_core/integrations/machine/machine.dart'
    show RunningProcesses;
import 'package:keel_core/integrations/task_runner/task_runner.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/repository/projects_repository.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';
import 'package:logger_rs/logger_rs.dart';

/// What launch does with a session the app left in the middle of a node.
enum InterruptedSessionAction { resume, abandon }

/// One session the app closed on while one of its nodes was running.
/// [reason] says why it cannot be resumed; empty when [action] is resume.
typedef InterruptedSession = ({
  String projectId,
  String sessionId,
  String nodeId,
  String nodeTitle,
  InterruptedSessionAction action,
  String reason,
});

/// What is running survives the app closing: the sessions of the projects and
/// the 1:1 chats.
///
/// A Claude turn leaves its process in a folder of its own (`SurvivingRuns` in
/// keel-core) and goes on without the app. The other providers end with it.
/// What this class does with that:
///
/// - **On quit** ([persistOnQuit]): the store only writes at chosen moments
///   (`ProjectsStore._persist`), never when a node goes `running` or when the
///   provider hands out its conversation id. Without this the disk holds an
///   older picture — a node already finished in memory still `running`, or
///   the conversation to resume missing. The chats in the middle of a turn
///   are saved with it.
/// - **After quit**: the turns in progress are let go. The CLIs that only
///   work with the app are killed once it is gone: with its stdin at EOF a
///   CLI finishes its turn on its own, and it would keep writing and
///   committing next to the node resumed below.
/// - **On launch** ([resumeOnLaunch]): the turns that went on are picked up
///   where the thread left them, with nothing asked twice. A session whose
///   process did not survive comes back with `isRunning` off and its node
///   `running`; it goes to `ProjectsStore.resumeWorkflow`, which reopens that
///   node, resumes the provider conversation when it still exists (or starts
///   the node clean with the case digest) and never reruns a `done` node. One
///   that cannot be resumed is closed as failed with the reason in its
///   thread, instead of staying a `running` ghost.
class SessionSurvival {
  SessionSurvival._();

  static final SessionSurvival instance = SessionSurvival._();

  /// How long quitting waits for the write before it lets the app go.
  static const _quitWriteBudget = Duration(seconds: 5);

  /// How long the reaper waits for the app to exit before giving up without
  /// killing anything: a quit that was cancelled keeps its CLIs.
  static const _reaperPatienceTicks = 150;

  AppLifecycleListener? _quitListener;

  /// The engine call that resumes a session. Replaced in tests, where it
  /// would start a real CLI.
  @visibleForTesting
  Future<void> Function(String projectId, String sessionId) resumeWorkflow =
      ProjectsStore.instance.resumeWorkflow;

  /// Main window only, after the MCP servers a turn needs are up. Completes
  /// once everything that is running is marked as running.
  Future<void> install() async {
    if (_quitListener != null) return;
    _quitListener = AppLifecycleListener(onExitRequested: _onExitRequested);
    await resumeOnLaunch();
  }

  /// Decides, for every session caught mid-node, whether it resumes or is
  /// closed as interrupted. A session is caught mid-node when it is still
  /// open and one of its nodes is `running` with no turn behind it: the
  /// session whose turn went on comes back with `isRunning` on.
  static List<InterruptedSession> planFor(
    List<Project> projects, {
    required bool Function(Session session) hasWorkflow,
  }) => [
    for (final project in projects)
      for (final session in project.sessions)
        if (session.status == SessionStatus.running && !session.isRunning)
          if (session.resolutionCase case final resolution?)
            for (final node
                in resolution.nodes
                    .where((node) => node.status == WorkNodeStatus.running)
                    .take(1))
              _decide(
                project: project,
                session: session,
                resolution: resolution,
                node: node,
                hasWorkflow: hasWorkflow(session),
              ),
  ];

  static InterruptedSession _decide({
    required Project project,
    required Session session,
    required ResolutionCase resolution,
    required WorkNode node,
    required bool hasWorkflow,
  }) {
    final reason = switch (resolution) {
      _ when !hasWorkflow => 'el workflow de la sesión ya no existe',
      ResolutionCase(status: final status)
          when status != ResolutionCaseStatus.active =>
        'el caso quedó «${status.name}»',
      ResolutionCase(preflight: final preflight) when !preflight.ready =>
        'el preflight del caso no está listo (${preflight.errorSummary})',
      _ => '',
    };
    return (
      projectId: project.id,
      sessionId: session.id,
      nodeId: node.id,
      nodeTitle: switch (node.title) {
        '' => node.id,
        final title => title,
      },
      action: switch (reason) {
        '' => InterruptedSessionAction.resume,
        _ => InterruptedSessionAction.abandon,
      },
      reason: reason,
    );
  }

  /// Writes what is in memory for the sessions and the chats that are running
  /// right now, and the screen that is open. One that fails does not keep the
  /// others from being written.
  Future<void> persistOnQuit() => (
    _persistRunningSessions(),
    AgentsService.instance.notifier.persistTurnsInFlight(),
    WorkspaceService.instance.notifier.rememberScreen(),
  ).wait;

  /// Only when one is running: the repository deletes from disk every project
  /// missing from the list it gets, and before the store loads that list is
  /// empty.
  Future<void> _persistRunningSessions() async {
    final projects = ProjectsStore.instance.data.projects;
    final anyRunning = projects.any(
      (project) => project.sessions.any((session) => session.isRunning),
    );
    if (!anyRunning) return;
    await ProjectsRepository().save(projects);
  }

  /// Goes back to every turn that went on without the app, resumes every
  /// session the last quit caught mid-node, and closes with its reason every
  /// one that cannot be.
  Future<void> resumeOnLaunch() async {
    final store = ProjectsStore.instance;
    final chats = AgentsService.instance.notifier;
    await (store.ready, chats.ready).wait;
    // Enforce the original deadline before the engine reattaches any turn.
    final saved = await KeelStore.instance?.entriesWithPrefix('supervisor_v1_');
    for (final record
        in saved ?? const <({String key, Map<String, dynamic> data})>[]) {
      final data = record.data;
      final end = data['window']?['until'];
      if (end is! int) continue;
      final deadline = DateTime.fromMillisecondsSinceEpoch(end * 1000);
      final owned = Map<String, String>.from(data['owned'] ?? {});
      for (final entry in owned.entries) {
        if (!deadline.isAfter(DateTime.now()) ||
            data['stopping'] != null ||
            data['paused'] == true ||
            data['recover'] == false) {
          store.abandonSession(
            entry.key,
            entry.value,
            'Supervisor · jornada pausada o fuera de horario',
          );
        } else {
          unawaited(
            _guardDeadline(record.key, entry.key, entry.value, deadline),
          );
        }
      }
    }
    final interrupted = planFor(
      store.data.projects,
      hasWorkflow: (session) => store.workflowOf(session) != null,
    );
    // The keys first: once a chat is on its way back it no longer counts as
    // left behind.
    final chatKeys = chats.survivingChatKeys;
    unawaited(chats.reattachSurvivingChats());
    unawaited(store.reattachSurvivingTurns(alsoClaimed: chatKeys));
    for (final session in interrupted) {
      switch (session.action) {
        case InterruptedSessionAction.resume:
          Log.i(
            'Resuming session ${session.sessionId} from node '
            '${session.nodeId} after the app closed',
          );
          unawaited(_resume(session));
        case InterruptedSessionAction.abandon:
          Log.w(
            'Session ${session.sessionId} cannot resume node '
            '${session.nodeId}: ${session.reason}',
          );
          store.abandonSession(
            session.projectId,
            session.sessionId,
            _interruptedMessage(session.nodeTitle, session.reason),
          );
      }
    }
  }

  Future<void> _guardDeadline(
    String key,
    String project,
    String session,
    DateTime deadline,
  ) async {
    await Future<void>.delayed(deadline.difference(DateTime.now()));
    final saved = await KeelStore.instance?.get(key);
    if (saved?['owned']?[project] == session) {
      ProjectsStore.instance.abandonSession(
        project,
        session,
        'Supervisor · fin de jornada',
      );
    }
  }

  Future<void> _resume(InterruptedSession session) async {
    try {
      await resumeWorkflow(session.projectId, session.sessionId);
    } on Object catch (error, stackTrace) {
      Log.e(
        'Resuming session ${session.sessionId} failed',
        error: error,
        stackTrace: stackTrace,
      );
      ProjectsStore.instance.abandonSession(
        session.projectId,
        session.sessionId,
        _interruptedMessage(session.nodeTitle, '$error'),
      );
    }
  }

  static String _interruptedMessage(String nodeTitle, String reason) =>
      'Keel se cerró con el paso «$nodeTitle» en curso y la sesión no se '
      'puede retomar sola: $reason. Corregí eso y reintentá el paso.';

  Future<AppExitResponse> _onExitRequested() async {
    try {
      await persistOnQuit().timeout(_quitWriteBudget);
    } on Object catch (error, stackTrace) {
      // Quitting is never held hostage: the sessions resume from the last
      // write the store did on its own.
      Log.e(
        'Could not save running sessions before quitting',
        error: error,
        stackTrace: stackTrace,
      );
    }
    // keel-debt: releaseForExit does not wait for a turn that was stopped an
    // instant ago, and quitting then leaves its process until the next launch
    // collects it; drop this note once keel-core waits for the stops on their
    // way.
    await TaskRunner.releaseForExit();
    await _reapCliProcessesAfterExit();
    return AppExitResponse.exit;
  }

  /// Hands the pids of the CLIs that end with the app to a detached shell
  /// that kills them once this app's pid is gone. Killing them from here,
  /// before exiting, would let the store see the turn fail and write that
  /// over the state just saved. The ones that go on without it are not here.
  Future<void> _reapCliProcessesAfterExit() async {
    final pids = RunningProcesses.pidsEndingWithApp;
    if (pids.isEmpty || !(Platform.isMacOS || Platform.isLinux)) return;
    try {
      await Process.start('/bin/sh', [
        '-c',
        r'app=$1; shift; i=0; '
            r'while kill -0 "$app" 2>/dev/null; do '
            r'i=$((i+1)); [ "$i" -gt '
            '$_reaperPatienceTicks'
            r' ] && exit 0; sleep 0.2; done; '
            r'kill -TERM "$@" 2>/dev/null',
        'keel-cli-reaper',
        '$pid',
        for (final cliPid in pids) '$cliPid',
      ], mode: ProcessStartMode.detached);
    } on ProcessException catch (error) {
      Log.e('Could not hand the CLI processes to the reaper', error: error);
    }
  }
}
