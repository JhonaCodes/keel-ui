import 'package:flutter/material.dart';

import 'package:keel_core/modules/workflows/model/workflow.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/rules/ui/widget/rule_multi_select.dart';
import 'package:keel_ui/src/modules/skills/ui/widget/skill_multi_select.dart';
import 'package:keel_ui/src/modules/tools/ui/widget/tool_multi_select.dart';

/// What one step of a workflow works with. Folded, it says what the step
/// declares: the three catalogs are long and most steps take their agent's.
class StepContextField extends StatelessWidget {
  const StepContextField({
    super.key,
    required this.step,
    required this.onChanged,
  });

  final WorkflowCapability step;
  final ValueChanged<WorkflowCapability> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(t.stepContextTitle),
      subtitle: Text(
        step.declaresContext
            ? t.stepContextSummary(
                step.skillNames.length,
                step.ruleNames.length,
                step.toolNames.length,
              )
            : t.stepContextInherited,
      ),
      children: [
        Text(t.stepContextHelp, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        SkillMultiSelect(
          selectedNames: step.skillNames,
          onChanged: (names) => onChanged(step.copyWith(skillNames: names)),
        ),
        const SizedBox(height: 12),
        RuleMultiSelect(
          selectedNames: step.ruleNames,
          onChanged: (names) => onChanged(step.copyWith(ruleNames: names)),
        ),
        const SizedBox(height: 12),
        ToolMultiSelect(
          selectedNames: step.toolNames,
          onChanged: (names) => onChanged(step.copyWith(toolNames: names)),
        ),
      ],
    );
  }
}
