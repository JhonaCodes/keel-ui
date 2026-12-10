import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/keel_remote/model/live_session.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/live_sessions_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// «Sesiones»: what every node reports it is running, grouped the way
/// keel-bot groups it — what waits on you, the active sessions, other work,
/// and what ended.
class KeelSessionsTab extends StatefulWidget {
  const KeelSessionsTab({super.key});

  @override
  State<KeelSessionsTab> createState() => _KeelSessionsTabState();
}

class _KeelSessionsTabState extends State<KeelSessionsTab> {
  @override
  void initState() {
    super.initState();
    LiveSessionsService.instance.notifier.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<LiveSessionsViewModel, LiveSessionsState>(
      viewmodel: LiveSessionsService.instance.notifier,
      build: (state, viewmodel, keep) => Column(
        crossAxisAlignment: .stretch,
        children: [
          KeelTabToolbar(onRefresh: viewmodel.refresh),
          KeelLoadingBar(loading: state.loading),
          Expanded(
            child: CatalogListBody(
              children: [
                if (state.failure case final failure?)
                  KeelFailureText(failure: failure),
                if (state.sessions.isEmpty && !state.loading)
                  KeelEmptyText(text: t.keelApiSessionsEmpty),
                ...state.groups.expand(
                  (entry) => [
                    CatalogGroupHeader(label: entry.$1.title(t)),
                    ...entry.$2.map(
                      (session) => _LiveSessionRow(session: session),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A session in one line: what it is, on which node and at which step, its
/// status as a pill and, when there is somewhere to go, «Abrir».
class _LiveSessionRow extends StatelessWidget {
  const _LiveSessionRow({required this.session});

  final LiveSession session;

  /// A session started by a task opens that task; Keel AI answering opens
  /// the chat with that node. Other work has nothing more to show here.
  VoidCallback? _opener(BuildContext context) {
    if (session.followedTaskId case final taskId?) {
      return () {
        Navigator.of(context).pop();
        WorkspaceService.instance.notifier.openRemoteTask(taskId);
      };
    }
    if (session.kind == LiveSessionKind.keelAi) {
      return () {
        Navigator.of(context).pop();
        WorkspaceService.instance.notifier.openServerChat(session.nodeId);
      };
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final open = _opener(context);
    return CatalogRow(
      listKey: KeelRemoteLists.sessions,
      id: '${session.nodeId}/${session.sessionId}',
      name: session.label,
      meta: TextSpan(text: session.detailLine(t)),
      leading: CatalogStatusDot(tone: session.tone),
      tag: CatalogPill(label: session.status, tone: session.tone),
      actions: [
        if (open case final onOpen?)
          CatalogTextAction(label: t.keelApiOpenTask, onPressed: onOpen),
      ],
    );
  }
}
