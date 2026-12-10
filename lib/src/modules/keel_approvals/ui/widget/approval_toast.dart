import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_action.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approvals_state.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/approvals_presentation.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_section_viewmodel.dart';

/// El aviso de una aprobación nueva, abajo a la derecha del área de
/// trabajo: uno a la vez, el más nuevo. No tapa nada más que su lugar y se
/// va solo a los 15 s; la aprobación sigue en la lista.
///
/// Vive fuera del Navigator de la app (en `DockShell`), así que no lleva
/// tooltips ni abre paneles por su cuenta: «Ver» le pide a la barra lateral
/// que abra la sección Keel.
class ApprovalToastHost extends StatelessWidget {
  const ApprovalToastHost({super.key});

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<ApprovalsViewModel, ApprovalsState>(
        viewmodel: ApprovalsService.instance.notifier,
        build: (state, viewmodel, keep) => switch (state.toast) {
          final toast? => ApprovalToast(
            key: ValueKey(toast.id),
            approval: toast,
            isAnswering: state.isAnswering(toast.id),
          ),
          null => const SizedBox.shrink(),
        },
      );
}

class ApprovalToast extends StatelessWidget {
  const ApprovalToast({
    super.key,
    required this.approval,
    required this.isAnswering,
  });

  static const double width = 340;

  final PendingApproval approval;
  final bool isAnswering;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.panel,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.brass),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            spacing: 8,
            children: [
              _ToastKicker(approval: approval),
              Text(
                approval.toHeadline(t),
                maxLines: 2,
                overflow: .ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  fontWeight: .w600,
                  color: AppColors.ink,
                ),
              ),
              if (approval.text.isNotEmpty)
                Text(
                  approval.text,
                  maxLines: 3,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              _ToastActions(approval: approval, isAnswering: isAnswering),
            ],
          ),
        ),
      ),
    );
  }
}

/// «🔐 Permiso · #con-app · hace un momento», y la cruz para cerrarlo.
class _ToastKicker extends StatelessWidget {
  const _ToastKicker({required this.approval});

  final PendingApproval approval;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      spacing: 6,
      children: [
        Icon(approval.category.icon, size: 13, color: AppColors.brass),
        Expanded(
          child: Text(
            approval.toMeta(t),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.brass),
          ),
        ),
        IconButton(
          onPressed: ApprovalsService.instance.notifier.dismissToast,
          icon: const Icon(Icons.close, size: 14),
          color: AppColors.inkSoft,
          constraints: const BoxConstraints.tightFor(width: 24, height: 24),
          padding: .zero,
        ),
      ],
    );
  }
}

/// Ver · Denegar · Aprobar. «Aprobar» da exactamente lo que se pidió; las
/// opciones más amplias están en la tarjeta de la sección.
class _ToastActions extends StatelessWidget {
  const _ToastActions({required this.approval, required this.isAnswering});

  final PendingApproval approval;
  final bool isAnswering;

  void _view() {
    ApprovalsService.instance.notifier.dismissToast();
    KeelSectionService.instance.notifier.openApprovals();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final approvals = ApprovalsService.instance.notifier;
    return Wrap(
      alignment: .end,
      spacing: 6,
      runSpacing: 6,
      children: [
        CatalogTextAction(label: t.approvalsToastView, onPressed: _view),
        CatalogTextAction(
          label: t.approvalsActionDeny,
          onPressed: isAnswering
              ? null
              : () => approvals.decide(approval, ApprovalAction.deny),
        ),
        CatalogTextAction(
          label: t.approvalsActionApprove,
          primary: true,
          onPressed: isAnswering
              ? null
              : () => approvals.decide(approval, approval.quickApproval),
        ),
      ],
    );
  }
}
