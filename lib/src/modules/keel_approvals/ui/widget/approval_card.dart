import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/pending_request_card.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/approvals_presentation.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';

/// Una aprobación esperando, con el pedido acotado a tres renglones y
/// «Ver completo» para leerlo entero en el panel lateral, con los mismos
/// botones. La de esta máquina ofrece todo lo que ofrece su chat; la de
/// otra, aprobar o denegar.
class ApprovalCard extends StatelessWidget {
  const ApprovalCard({
    super.key,
    required this.approval,
    required this.isAnswering,
  });

  final PendingApproval approval;

  /// Su respuesta va en camino: los botones se apagan y el panel de «Ver
  /// completo» se cierra.
  final bool isAnswering;

  @override
  Widget build(BuildContext context) => PendingRequestCard(
    icon: approval.category.icon,
    title: approval.toHeadline(AppLocalizations.of(context)),
    body: approval.text,
    isVerbatim: approval.isVerbatim,
    isAnswered: isAnswering,
    actions: ApprovalActions(approval: approval, isAnswering: isAnswering),
  );
}

/// La línea de datos (sesión, agente, hace cuánto) y los botones: «Abrir la
/// sesión» o el aviso de otra máquina a la izquierda, las decisiones a la
/// derecha.
class ApprovalActions extends StatelessWidget {
  const ApprovalActions({
    super.key,
    required this.approval,
    required this.isAnswering,
  });

  final PendingApproval approval;
  final bool isAnswering;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 8,
      children: [
        CatalogDetailText(approval.toMeta(t), soft: true),
        Wrap(
          alignment: .end,
          crossAxisAlignment: .center,
          spacing: 6,
          runSpacing: 6,
          children: [
            if (approval.opensSession)
              _OpenSessionLink(approval: approval)
            else if (!approval.isLocal)
              _OtherMachineHint(text: t.approvalsOtherMachineHint),
            ...approval.actions.map(
              (action) => CatalogTextAction(
                label: action.toLabel(t),
                primary: approval.isPrimary(action),
                onPressed: isAnswering
                    ? null
                    : () => ApprovalsService.instance.notifier.decide(
                        approval,
                        action,
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// «Abrir la sesión ↗»: cierra los paneles y muestra la sesión que pide.
class _OpenSessionLink extends StatelessWidget {
  const _OpenSessionLink({required this.approval});

  final PendingApproval approval;

  void _open(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    ApprovalsService.instance.notifier.openSession(approval);
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => _open(context),
    style: TextButton.styleFrom(
      foregroundColor: AppColors.inkSoft,
      visualDensity: .compact,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      textStyle: const TextStyle(fontSize: 11.5),
    ),
    icon: const Icon(Icons.north_east_rounded, size: 13),
    label: Text(AppLocalizations.of(context).approvalsOpenSession),
  );
}

class _OtherMachineHint extends StatelessWidget {
  const _OtherMachineHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
    ),
  );
}
