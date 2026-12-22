import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/hooks/model/hook.dart';
import 'package:keel_core/modules/rules/model/rule.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/rules/ui/screen/rule_form_screen.dart';
import 'package:keel_ui/src/modules/rules/ui/widget/rule_activation_field.dart';
import 'package:keel_ui/src/modules/rules/viewmodel/rules_viewmodel.dart';

/// Una regla en la lista: una línea con «primera frase · agentes · hook»;
/// abierta, su contenido entero, el hook que la hace cumplir y quién la
/// tiene.
class RuleTile extends StatelessWidget {
  const RuleTile({super.key, required this.rule});

  final Rule rule;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.ruleDeleteTitle,
      body: t.ruleDeleteBody(rule.name),
      destructive: true,
    );
    if (confirmed) RulesService.instance.notifier.deleteRule(rule.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = RulesService.instance.notifier;
    final locked = viewmodel.isLocked(rule);
    final summary = viewmodel.summaryOf(rule);
    final agents = viewmodel.agentsWith(rule);
    final enforcers = viewmodel.enforcersOf(rule);
    return CatalogRow(
      listKey: RulesViewModel.listKey,
      id: rule.id,
      name: rule.name,
      meta: TextSpan(
        children: [
          TextSpan(
            text: [
              if (rule.activation != RuleActivation.always)
                ruleActivationLabel(rule.activation, t),
              if (summary.isNotEmpty) summary,
              if (agents.isNotEmpty) t.ruleAgentCount(agents.length),
            ].join(' · '),
          ),
          if (enforcers.isNotEmpty) ...[
            const TextSpan(text: ' · '),
            TextSpan(text: t.ruleHook, style: CatalogMetaStyle.ok),
          ],
        ],
      ),
      actions: [
        CatalogLockButton(
          kind: CatalogLockKind.rule,
          name: rule.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openRuleFormScreen(context, initial: rule),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _RuleDetail(rule: rule, agents: agents, enforcers: enforcers),
    );
  }
}

class _RuleDetail extends StatelessWidget {
  const _RuleDetail({
    required this.rule,
    required this.agents,
    required this.enforcers,
  });

  final Rule rule;
  final List<String> agents;
  final List<Hook> enforcers;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        CatalogCodeBlock(rule.content, maxLines: 16),
        CatalogDetailGrid(
          entries: [
            if (enforcers.isNotEmpty)
              (t.ruleEnforcedByLabel, _RuleEnforcers(hooks: enforcers)),
            if (agents.isNotEmpty)
              (t.ruleHeldByLabel, CatalogChips(names: agents, max: 4)),
          ],
        ),
      ],
    );
  }
}

/// Cada hook que la hace cumplir, con su evento y su matcher.
class _RuleEnforcers extends StatelessWidget {
  const _RuleEnforcers({required this.hooks});

  final List<Hook> hooks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .start,
      spacing: 3,
      children: [
        ...hooks.map(
          (hook) => Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: t.ruleEnforcedByHook(hook.name),
                  style: CatalogMetaStyle.ok,
                ),
                const TextSpan(text: ' '),
                TextSpan(
                  text: hook.toWhereLabel(t),
                  style: CatalogMetaStyle.soft,
                ),
              ],
            ),
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

extension HookWhereLabel on Hook {
  /// «(PreToolUse en Bash)», o solo el evento si no tiene matcher.
  String toWhereLabel(AppLocalizations t) => switch (matcher) {
    '' => t.ruleHookEvent(event.alias),
    _ => t.ruleHookWhere(event.alias, matcher),
  };
}
