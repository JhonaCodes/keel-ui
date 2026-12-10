import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_node.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_nodes_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/remote_tasks_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

Future<void> openNewRemoteTaskForm(BuildContext context) {
  return showFormPanel<void>(context, child: const NewRemoteTaskForm());
}

/// «Nueva tarea»: a type, the online node it goes to, an optional project
/// and a JSON payload. Only nodes online now can be chosen.
class NewRemoteTaskForm extends StatefulWidget {
  const NewRemoteTaskForm({super.key});

  @override
  State<NewRemoteTaskForm> createState() => _NewRemoteTaskFormState();
}

class _NewRemoteTaskFormState extends State<NewRemoteTaskForm> {
  final _type = TextEditingController();
  final _project = TextEditingController();
  final _payload = TextEditingController(text: '{}');
  String? _nodeId;
  RemoteTaskDraftProblem? _problem;
  KeelApiFailure? _failure;
  bool _sending = false;

  @override
  void dispose() {
    _type.dispose();
    _project.dispose();
    _payload.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final tasks = RemoteTasksService.instance.notifier;
    final draft = RemoteTaskDraft(
      type: _type.text,
      nodeId: _nodeId,
      project: _project.text,
      payloadJson: _payload.text,
    );
    final problem = tasks.problemOf(draft);
    setState(() {
      _problem = problem;
      _failure = null;
      _sending = problem == null;
    });
    if (problem != null) return;
    final created = await tasks.create(draft);
    if (!mounted) return;
    switch (created) {
      case Ok():
        Navigator.of(context).pop();
      case Err(:final error):
        setState(() {
          _failure = error;
          _sending = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(title: t.keelApiNewTask),
      body: ReactiveViewModelBuilder<KeelNodesViewModel, KeelNodesState>(
        viewmodel: KeelNodesService.instance.notifier,
        build: (nodes, viewmodel, keep) {
          final online = nodes.onlineWorkers;
          final chosen = nodes.byId(_nodeId);
          return SettingsPane(
            children: [
              SettingsCard(
                busy: _sending,
                children: [
                  SettingsCardBody(
                    child: Column(
                      crossAxisAlignment: .stretch,
                      spacing: 12,
                      children: [
                        SettingsTextField(
                          controller: _type,
                          label: t.keelApiTaskTypeLabel,
                          hint: t.keelApiTaskTypeHint,
                        ),
                        if (online.isEmpty)
                          SettingsWarning(text: t.keelApiTaskNoOnlineNodes)
                        else
                          _NodePicker(
                            online: online,
                            selected: nodes.isOnlineWorker(_nodeId)
                                ? _nodeId
                                : null,
                            onChanged: (id) => setState(() => _nodeId = id),
                          ),
                        SettingsTextField(
                          controller: _project,
                          label: t.keelApiTaskProjectLabel,
                        ),
                        if (chosen case final node?
                            when node.projects.isNotEmpty)
                          _ProjectChoices(
                            node: node,
                            onPick: (name) =>
                                setState(() => _project.text = name),
                          ),
                        SettingsTextField(
                          controller: _payload,
                          label: t.keelApiTaskPayloadLabel,
                          minLines: 4,
                          maxLines: 12,
                        ),
                        if (_problem case final problem?)
                          SettingsWarning(text: problem.message(t)),
                        if (_failure case final failure?)
                          KeelFailureText(failure: failure),
                        Align(
                          alignment: .centerRight,
                          child: CatalogTextAction(
                            label: t.keelApiTaskCreate,
                            primary: true,
                            onPressed: _sending || online.isEmpty
                                ? null
                                : _submit,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The online node the task goes to.
class _NodePicker extends StatelessWidget {
  const _NodePicker({
    required this.online,
    required this.selected,
    required this.onChanged,
  });

  final List<KeelNode> online;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      // A node that goes offline leaves the list: a new key rebuilds the
      // field instead of keeping a value it no longer offers.
      key: ValueKey(online.map((node) => node.id).join(',')),
      initialValue: selected,
      isDense: true,
      dropdownColor: AppColors.raise,
      style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
      decoration: InputDecoration(
        isDense: true,
        labelText: t.keelApiTaskNodeLabel,
        labelStyle: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
        filled: true,
        fillColor: AppColors.panel,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.userBubbleBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.brass),
        ),
      ),
      items: [
        ...online.map(
          (node) => DropdownMenuItem<String>(
            value: node.id,
            child: Text(node.choiceLabel),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }
}

/// The projects the chosen node reported, one click each.
class _ProjectChoices extends StatelessWidget {
  const _ProjectChoices({required this.node, required this.onPick});

  final KeelNode node;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        ...node.projects.map(
          (name) => CatalogFilterChip(
            label: name,
            selected: false,
            onTap: () => onPick(name),
          ),
        ),
      ],
    );
  }
}
