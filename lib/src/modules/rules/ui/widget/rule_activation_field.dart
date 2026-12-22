import 'package:flutter/material.dart';

import 'package:keel_core/modules/rules/model/rule.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';

/// The name of an activation, as the form and the list show it.
String ruleActivationLabel(RuleActivation activation, AppLocalizations t) =>
    switch (activation) {
      RuleActivation.always => t.ruleActivationAlways,
      RuleActivation.onDemand => t.ruleActivationOnDemand,
      RuleActivation.byFiles => t.ruleActivationByFiles,
    };

/// When a rule is in front of the agent: the choice, what it means, and the
/// fields that choice needs. Controlled for [activation]; the two texts live
/// in the form's controllers.
class RuleActivationField extends StatelessWidget {
  const RuleActivationField({
    super.key,
    required this.activation,
    required this.onChanged,
    required this.description,
    required this.files,
  });

  final RuleActivation activation;
  final ValueChanged<RuleActivation> onChanged;
  final TextEditingController description;
  final TextEditingController files;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.ruleActivationTitle, style: text.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<RuleActivation>(
          showSelectedIcon: false,
          segments: [
            for (final value in RuleActivation.values)
              ButtonSegment(
                value: value,
                label: Text(ruleActivationLabel(value, t)),
              ),
          ],
          selected: {activation},
          onSelectionChanged: (selection) => onChanged(selection.single),
        ),
        const SizedBox(height: 6),
        Text(switch (activation) {
          RuleActivation.always => t.ruleActivationAlwaysHelp,
          RuleActivation.onDemand => t.ruleActivationOnDemandHelp,
          RuleActivation.byFiles => t.ruleActivationByFilesHelp,
        }, style: text.bodySmall),
        if (activation != RuleActivation.always) ...[
          const SizedBox(height: 12),
          TextField(
            controller: description,
            decoration: InputDecoration(labelText: t.ruleDescriptionLabel),
          ),
        ],
        if (activation == RuleActivation.byFiles) ...[
          const SizedBox(height: 12),
          TextField(
            controller: files,
            decoration: InputDecoration(
              labelText: t.ruleFilesLabel,
              helperText: t.ruleFilesHelp,
            ),
          ),
        ],
      ],
    );
  }
}
