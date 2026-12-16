import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';
import 'package:keel_core/integrations/machine/machine.dart'
    show RunningProcesses;
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/repository/projects_repository.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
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

/// Project sessions survive the app closing.
///
/// A node's turn is a CLI process piped into an isolate of this app, talking
/// to MCP servers this app serves on loopback. None of that outlives the app,
/// so the process cannot be left running and re-attached later. What survives
/// is the session on disk, and this class makes it enough:
///
/// - **On quit** ([persistOnQuit]): the store only writes at chosen moments
///   (`ProjectsStore._persist`), never when a node goes `running` or when the
///   provider hands out its conversation id. Without this the disk holds an
///   older picture — a node already finished in memory still `running`, or
///   the conversation to resume missing.
/// - **After quit**: the CLIs of the dead app are killed once the app is
///   gone. With its stdin at EOF a CLI finishes its turn on its own, and it
///   would keep writing and committing next to the node resumed below.
/// - **On launch** ([resumeOnLaunch]): keel-core's revive turns `isRunning`
///   off and leaves the node `running`; nothing resumed it. Each such session
///   goes back to `ProjectsStore.resumeWorkflow`, which reopens that node,
///   resumes the provider conversation when it still exists (or starts the
///   node clean with the case digest) and never reruns a `done` node. One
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

  /// Main window only, after the MCP servers a turn needs are up.
  void install() {
    if (_quitListener != null) return;
    _quitListener = AppLifecycleListener(onExitRequested: _onExitRequested);
    unawaited(resumeOnLaunch());
  }

  /// Decides, for every session caught mid-node, whether it resumes or is
  /// closed as interrupted. A session is caught mid-node when it is still
  /// open and one of its nodes is `running`: nothing runs before launch, so
  /// that node has no turn behind it.
  static List<InterruptedSession> planFor(
    List<Project> projects, {
    required bool Function(Session session) hasWorkflow,
  }) => [
    for (final project in projects)
      for (final session in project.sessions)
        if (session.status == SessionStatus.running)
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

  /// Writes what is in memory for the sessions that are running right now.
  ///
  /// Only when one is: the repository deletes from disk every project missing
  /// from the list it gets, and before the store loads that list is empty.
  Future<void> persistOnQuit() async {
    final projects = ProjectsStore.instance.data.projects;
    final anyRunning = projects.any(
      (project) => project.sessions.any((session) => session.isRunning),
    );
    if (!anyRunning) return;
    await ProjectsRepository().save(projects);
  }

  /// Resumes every session the last quit caught mid-node, and closes with
  /// its reason every one that cannot be.
  Future<void> resumeOnLaunch() async {
    final store = ProjectsStore.instance;
    await store.ready;
    final interrupted = planFor(
      store.data.projects,
      hasWorkflow: (session) => store.workflowOf(session) != null,
    );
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
    await _reapCliProcessesAfterExit();
    return AppExitResponse.exit;
  }

  /// Hands the live CLI pids to a detached shell that kills them once this
  /// app's pid is gone. Killing them from here, before exiting, would let
  /// the store see the turn fail and write that over the state just saved.
  Future<void> _reapCliProcessesAfterExit() async {
    final pids = RunningProcesses.pids;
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
