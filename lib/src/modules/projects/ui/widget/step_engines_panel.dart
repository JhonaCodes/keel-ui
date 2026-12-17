import 'package:flutter/material.dart';

import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/agents/ui/agent_engine_presentation.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/engine_chain_editor.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

/// Opens the panel that sets the engines step [stepId] of [workflowId] runs
/// on in [project].
Future<void> openStepEnginesPanel(
  BuildContext context, {
  required Project project,
  required AgentProfile member,
  required String workflowId,
  required String stepId,
  required String stepTitle,
}) {
  return showFormPanel<void>(
    context,
    width: 460,
    child: StepEnginesPanel(
      project: project,
      member: member,
      workflowId: workflowId,
      stepId: stepId,
      stepTitle: stepTitle,
    ),
  );
}

/// The engines one workflow step runs on in one project, in the order they
/// are tried. The most specific level: it wins over the member's engines in
/// the project and over the agent's own.
class StepEnginesPanel extends StatefulWidget {
  const StepEnginesPanel({
    super.key,
    required this.project,
    required this.member,
    required this.workflowId,
    required this.stepId,
    required this.stepTitle,
    this.catalog,
  });

  final Project project;
  final AgentProfile member;
  final String workflowId;
  final String stepId;
  final String stepTitle;
  final RemoteModelCatalog? catalog;

  @override
  State<StepEnginesPanel> createState() => _StepEnginesPanelState();
}

class _StepEnginesPanelState extends State<StepEnginesPanel> {
  ProjectsViewModel get _projects => ProjectsService.instance.notifier;

  late bool _usesMemberEngines = !_projects.hasStepEngines(
    widget.project,
    widget.workflowId,
    widget.stepId,
  );

  /// Starts at what the step runs on today, so editing begins from there.
  late List<AgentEngine> _engines = _projects.engineChainOf(
    widget.project,
    widget.member,
    workflowId: widget.workflowId,
    nodeId: widget.stepId,
  );

  late final List<AgentEngine> _memberEngines = _projects.engineChainOf(
    widget.project,
    widget.member,
  );

  String? _error;

  void _save() {
    final error = _projects.setWorkflowNodeEngines(
      widget.project.id,
      widget.workflowId,
      widget.stepId,
      _usesMemberEngines ? const [] : _engines,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(t.stepEnginesTitle(widget.stepTitle))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(
            t.stepEnginesScope(widget.project.name),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: .zero,
            title: Text(t.stepEnginesInherit),
            subtitle: Text(
              t.stepEnginesMemberChain(
                _memberEngines.toChainLabel(none: t.engineChainNone),
              ),
            ),
            value: _usesMemberEngines,
            onChanged: (value) => setState(() => _usesMemberEngines = value),
          ),
          if (!_usesMemberEngines) ...[
            const SizedBox(height: 12),
            EngineChainEditor(
              engines: _engines,
              includesPrimary: true,
              catalog: widget.catalog,
              onChanged: (engines) => setState(() => _engines = engines),
            ),
          ],
          if (_error case final String message) ...[
            const SizedBox(height: 12),
            Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: Text(t.buttonSave)),
        ],
      ),
    );
  }
}
