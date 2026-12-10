import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_tasks_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/screen/new_remote_task_form.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/remote_tasks_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// «Tareas»: the queue, a status filter, «Nueva tarea», and a click to
/// follow one in the central area.
class KeelTasksTab extends StatefulWidget {
  const KeelTasksTab({super.key});

  @override
  State<KeelTasksTab> createState() => _KeelTasksTabState();
}

class _KeelTasksTabState extends State<KeelTasksTab> {
  @override
  void initState() {
    super.initState();
    RemoteTasksService.instance.notifier.refresh();
    // «Nueva tarea» only offers nodes online now.
    KeelNodesService.instance.notifier.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<RemoteTasksViewModel, RemoteTasksState>(
      viewmodel: RemoteTasksService.instance.notifier,
      build: (state, viewmodel, keep) {
        final now = DateTime.now();
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            KeelTabToolbar(
              onRefresh: viewmodel.refresh,
              leading: [
                CatalogFilterChip(
                  label: t.keelApiFilterAll,
                  selected: state.filter == null,
                  onTap: () => viewmodel.filterBy(null),
                ),
                ...RemoteTaskStatus.values.map(
                  (status) => CatalogFilterChip(
                    label: status.label(t),
                    selected: state.filter == status,
                    onTap: () => viewmodel.filterBy(status),
                  ),
                ),
              ],
              trailing: [
                CatalogTextAction(
                  label: t.keelApiNewTask,
                  primary: true,
                  onPressed: () => openNewRemoteTaskForm(context),
                ),
              ],
            ),
            KeelLoadingBar(loading: state.loading),
            Expanded(
              child: CatalogListBody(
                children: [
                  if (state.failure case final failure?)
                    KeelFailureText(failure: failure),
                  if (state.tasks.isEmpty && !state.loading)
                    KeelEmptyText(text: t.keelApiTasksEmpty),
                  ...state.tasks.map((task) => _TaskRow(task: task, now: now)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A task in one line: its type, status, node, project and when; opened,
/// the step it is on, its report or its error.
class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.now});

  final RemoteTask task;
  final DateTime now;

  void _open(BuildContext context) {
    Navigator.of(context).pop();
    WorkspaceService.instance.notifier.openRemoteTask(task.id);
  }

  Future<void> _cancel(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    final failure = await RemoteTasksService.instance.notifier.cancel(task.id);
    if (failure case final refused?) {
      messenger.showSnackBar(SnackBar(content: Text(refused.message(t))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogRow(
      listKey: KeelRemoteLists.tasks,
      id: task.id,
      name: task.type,
      meta: TextSpan(text: task.detailLine(t, now)),
      leading: CatalogStatusDot(tone: task.status.tone),
      actions: [
        CatalogTextAction(
          label: t.keelApiOpenTask,
          onPressed: () => _open(context),
        ),
        if (task.canCancel)
          CatalogIconAction(
            icon: Icons.cancel_outlined,
            tooltip: t.keelApiCancelTask,
            danger: true,
            onPressed: () => _cancel(context),
          ),
      ],
      body: task.hasPeek ? _TaskPeek(task: task) : null,
    );
  }
}

/// What the node says about the task so far.
class _TaskPeek extends StatelessWidget {
  const _TaskPeek({required this.task});

  final RemoteTask task;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 8,
    children: [
      if (task.liveStep case final step?) CatalogDetailText(step, soft: true),
      if (task.report case final report?) CatalogDescription(report),
      if (task.errorText case final error?) SettingsWarning(text: error),
    ],
  );
}
