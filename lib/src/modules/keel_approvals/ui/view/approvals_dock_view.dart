import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_header.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approvals_state.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/view/approvals_pending_view.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_section_viewmodel.dart';

/// Las aprobaciones en la columna derecha: las mismas tarjetas y botones
/// que la sección Keel, sin salir de lo que estás haciendo.
class ApprovalsDockView extends StatelessWidget {
  const ApprovalsDockView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<ApprovalsViewModel, ApprovalsState>(
      viewmodel: ApprovalsService.instance.notifier,
      build: (state, viewmodel, keep) => Column(
        crossAxisAlignment: .stretch,
        children: [
          DockHeader(
            title: t.keelSectionApprovals,
            pill: DockPill(label: t.approvalsCount(state.pendingCount)),
            actions: [
              DockHeaderAction(
                tooltip: t.keelApiRefresh,
                icon: Icons.refresh,
                onPressed: viewmodel.refresh,
              ),
              DockHeaderAction(
                tooltip: t.keelSectionTitle,
                icon: Icons.open_in_new_rounded,
                onPressed: KeelSectionService.instance.notifier.openApprovals,
              ),
            ],
          ),
          const Expanded(child: ApprovalsPendingView(compact: true)),
        ],
      ),
    );
  }
}
