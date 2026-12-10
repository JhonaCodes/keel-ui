import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/model/desktop_node_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// «Reglas de aprobación»: las auto-aprobaciones de esta máquina — las
/// sesiones con «Aceptar todo» encendido, cuyos permisos se aprueban solos.
class ApprovalRulesView extends StatelessWidget {
  const ApprovalRulesView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<DesktopNodeViewModel, DesktopNodeState>(
      viewmodel: DesktopNodeService.instance.notifier,
      build: (node, viewmodel, keep) => SettingsPane(
        title: t.keelSectionApprovalRules,
        description: t.approvalRulesIntro,
        children: [
          if (!node.isOn)
            CatalogDetailText(t.approvalRulesNodeOff, soft: true)
          else if (node.autoApproved.isEmpty)
            KeelEmptyText(text: t.approvalRulesEmpty)
          else
            SettingsCard(
              title: t.keelThisPcAutoApprove,
              children: [
                ...node.autoApproved.map(
                  (session) => SettingsRow(label: session.label),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
