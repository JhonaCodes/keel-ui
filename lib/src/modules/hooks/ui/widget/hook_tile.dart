import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/hooks/model/hook.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/hooks/ui/screen/hook_form_screen.dart';
import 'package:keel_ui/src/modules/hooks/viewmodel/hooks_viewmodel.dart';

/// Las asignaciones de un hook: cuántos agentes y cuántos proyectos lo
/// tienen.
typedef HookAssignments = ({int profiles, int projects});

/// Un hook en la lista: punto verde si está activo, gris si está pausado, y
/// una línea con «evento · matcher · alcance · regla que cumple»; abierto,
/// el comando, la regla que cumple y el alcance.
class HookTile extends StatelessWidget {
  const HookTile({super.key, required this.hook});

  final Hook hook;

  /// Borrar un hook lo saca de TODOS lados, así que el diálogo dice
  /// exactamente qué está soltando antes de hacerlo. Una lista de
  /// asignaciones que apunta a un guardarraíl borrado miente sobre qué está
  /// protegido — por eso no se deja colgada, y por eso hay que avisarlo.
  Future<void> _confirmAndDelete(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final viewmodel = HooksService.instance.notifier;
    final assignments = viewmodel.assignmentsOf(hook.name);
    final confirmed = await confirmWithCard(
      context,
      title: t.hookDeleteTitle,
      body: switch (assignments) {
        (profiles: 0, projects: 0) => t.hookDeleteBodyUnassigned(hook.name),
        _ => t.hookDeleteBodyAssigned(
          hook.name,
          assignments.toAssignmentLabel(t),
        ),
      },
      destructive: true,
    );
    if (confirmed) viewmodel.deleteHook(hook.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = HooksService.instance.notifier;
    final locked = viewmodel.isLocked(hook);
    final assignments = viewmodel.assignmentsOf(hook.name);
    return CatalogRow(
      listKey: HooksViewModel.listKey,
      id: hook.id,
      name: hook.name,
      leading: CatalogStatusDot(tone: hook.enabled ? .green : .faint),
      meta: TextSpan(
        children: [
          TextSpan(text: hook.toPlaceLabel(t)),
          if (!hook.enabled) ...[
            const TextSpan(text: ' · '),
            TextSpan(text: t.hookPaused, style: CatalogMetaStyle.error),
          ],
          const TextSpan(text: ' · '),
          TextSpan(text: hook.toReachLabel(t, assignments)),
        ],
      ),
      actions: [
        CatalogLockButton(
          kind: CatalogLockKind.hook,
          name: hook.name,
          size: 16,
          compact: true,
        ),
        CatalogIconAction(
          icon: hook.enabled
              ? Icons.pause_circle_outline
              : Icons.play_circle_outline,
          tooltip: hook.enabled ? t.hookPause : t.hookResume,
          onPressed: locked
              ? null
              : () => viewmodel.setEnabled(hook.id, !hook.enabled),
        ),
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: locked
              ? null
              : () => openHookFormScreen(context, initial: hook),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => _confirmAndDelete(context),
        ),
      ],
      body: _HookDetail(hook: hook, assignments: assignments),
    );
  }
}

class _HookDetail extends StatelessWidget {
  const _HookDetail({required this.hook, required this.assignments});

  final Hook hook;
  final HookAssignments assignments;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (hook.description.isNotEmpty) CatalogDescription(hook.description),
        CatalogDetailGrid(
          entries: [
            (t.hookEventLabel, CatalogDetailText(hook.toEventLabel(t))),
            (t.hookCommandLabel, _HookBodyView(body: hook.body)),
            if (hook.enforces.isNotEmpty)
              (t.hookEnforcesLabel, CatalogChips(names: hook.enforces)),
            (
              t.hookScopeLabel,
              CatalogDetailText(hook.toScopeLabel(t, assignments)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Lo que corre el hook: el comando en un bloque, o la tool registrada.
class _HookBodyView extends StatelessWidget {
  const _HookBodyView({required this.body});

  final HookBody body;

  @override
  Widget build(BuildContext context) => switch (body) {
    HookCommand(:final command) => CatalogCodeBlock(command, maxLines: 8),
    HookToolRef(:final toolName) => CatalogDetailText(
      AppLocalizations.of(context).hookRunsTool(toolName),
    ),
  };
}

extension HookListLabels on Hook {
  /// «PreToolUse · en Bash».
  String toPlaceLabel(AppLocalizations t) => [
    event.alias,
    if (matcher.isNotEmpty) t.hookOnMatcher(matcher),
  ].join(' · ');

  /// «PreToolUse, cuando la tool coincide con Bash».
  String toEventLabel(AppLocalizations t) => switch (matcher) {
    '' => event.alias,
    _ => t.hookEventWhen(event.alias, matcher),
  };

  /// «global (todos los agentes)» o a quién está asignado.
  String toScopeLabel(AppLocalizations t, HookAssignments assignments) =>
      switch (isGlobal) {
        true => t.hookScopeGlobal,
        false => assignments.toAssignmentLabel(t),
      };

  /// El resto de la línea de la lista: «solo Claude · global · cumple
  /// confirm-commit-and-pr».
  String toReachLabel(AppLocalizations t, HookAssignments assignments) => [
    if (!event.isPortable) t.hookOnlyClaude,
    switch (isGlobal) {
      true => t.labelGlobal,
      false => assignments.toAssignmentLabel(t),
    },
    if (enforces.isNotEmpty) t.hookEnforces(enforces.join(', ')),
  ].join(' · ');
}

extension HookAssignmentsLabel on HookAssignments {
  /// «3 agentes», «1 proyecto», «2 agentes y 1 proyecto» o «sin asignar».
  String toAssignmentLabel(AppLocalizations t) => switch (this) {
    (profiles: 0, projects: 0) => t.hookUnassigned,
    (profiles: final profiles, projects: 0) => t.hookAgentCount(profiles),
    (profiles: 0, projects: final projects) => t.hookProjectCount(projects),
    (profiles: final profiles, projects: final projects) =>
      t.hookAgentsAndProjects(
        t.hookAgentCount(profiles),
        t.hookProjectCount(projects),
      ),
  };
}
