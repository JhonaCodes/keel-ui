import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_notice_bubble.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_tasks_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/remote_task_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// The central area following one task of the Keel API: its status, its
/// result and what the node reported, read again every few seconds while it
/// runs.
class RemoteTaskView extends StatefulWidget {
  const RemoteTaskView({super.key});

  @override
  State<RemoteTaskView> createState() => _RemoteTaskViewState();
}

class _RemoteTaskViewState extends State<RemoteTaskView> {
  @override
  void initState() {
    super.initState();
    RemoteTaskService.instance.notifier.watch();
  }

  @override
  void dispose() {
    RemoteTaskService.instance.notifier.unwatch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<RemoteTaskViewModel, RemoteTaskFollowState>(
      viewmodel: RemoteTaskService.instance.notifier,
      build: (state, viewmodel, keep) => Column(
        crossAxisAlignment: .stretch,
        children: [
          _RemoteTaskHeader(state: state),
          KeelLoadingBar(loading: state.loading),
          Expanded(
            child: SelectionArea(
              child: SettingsPane(
                children: [
                  if (state.failure case final failure?)
                    KeelFailureText(failure: failure),
                  if (state.task case final task?) ...[
                    _RemoteTaskResultCard(task: task),
                    _RemoteTaskEvents(events: state.events),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteTaskHeader extends StatelessWidget {
  const _RemoteTaskHeader({required this.state});

  final RemoteTaskFollowState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final task = state.task;
    final viewmodel = RemoteTaskService.instance.notifier;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 10,
        children: [
          if (task case final current?)
            CatalogStatusDot(tone: current.status.tone),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 2,
              children: [
                Text(
                  task?.type ?? state.taskId ?? '',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: .w600,
                    color: AppColors.ink,
                  ),
                ),
                if (task case final current?)
                  Text(
                    current.detailLine(t, DateTime.now()),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
              ],
            ),
          ),
          CatalogIconAction(
            icon: Icons.refresh,
            tooltip: t.keelApiRefresh,
            onPressed: viewmodel.refresh,
          ),
          if (task?.canCancel ?? false)
            CatalogTextAction(
              label: t.keelApiCancelTask,
              onPressed: viewmodel.cancel,
            ),
        ],
      ),
    );
  }
}

/// What the node closed the task with: its report, its error, its PR.
class _RemoteTaskResultCard extends StatelessWidget {
  const _RemoteTaskResultCard({required this.task});

  final RemoteTask task;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final result = task.result;
    if (result == null) return const SizedBox.shrink();
    return SettingsCard(
      title: t.keelApiTaskSummary,
      children: [
        SettingsCardBody(
          child: Column(
            crossAxisAlignment: .start,
            spacing: 8,
            children: [
              if (task.liveStep case final step?)
                CatalogDetailText(step, soft: true),
              if (task.report case final report?)
                MarkdownText(report, color: AppColors.ink),
              if (result.error case final error?)
                ChatNoticeBubble(
                  role: ChatRole.error,
                  text: error,
                  fontSize: 13,
                ),
              if (result.prUrl case final prUrl?)
                CatalogTextAction(
                  label: prUrl,
                  onPressed: () => openExternalUrl(prUrl),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The task's history, oldest first, each entry read as Markdown.
class _RemoteTaskEvents extends StatelessWidget {
  const _RemoteTaskEvents({required this.events});

  final List<RemoteTaskEvent> events;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final now = DateTime.now();
    return SettingsCard(
      title: t.keelApiTaskEvents,
      children: [
        if (events.isEmpty)
          SettingsCardBody(
            child: CatalogDetailText(t.keelApiTaskNoEvents, soft: true),
          ),
        ...events.map((event) => _RemoteTaskEventEntry(event: event, now: now)),
      ],
    );
  }
}

class _RemoteTaskEventEntry extends StatelessWidget {
  const _RemoteTaskEventEntry({required this.event, required this.now});

  final RemoteTaskEvent event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final body = event.markdown;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 6,
        children: [
          Text(
            event.headerLine(t, now),
            style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
          ),
          if (body.trim().isNotEmpty)
            MarkdownText(body, color: AppColors.ink, fontSize: 13.5),
        ],
      ),
    );
  }
}
