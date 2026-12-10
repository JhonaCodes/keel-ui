import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_filter.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_group.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approvals_state.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/approvals_presentation.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/widget/approval_card.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// Las aprobaciones esperando, de todas las máquinas: los filtros, cuántas
/// hay y una tarjeta por cada una, agrupadas por máquina. En la sección Keel
/// lleva su título; en la columna derecha ([compact]) no, porque la columna
/// ya tiene encabezado.
class ApprovalsPendingView extends StatelessWidget {
  const ApprovalsPendingView({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<ApprovalsViewModel, ApprovalsState>(
      viewmodel: ApprovalsService.instance.notifier,
      build: (state, viewmodel, keep) => Column(
        crossAxisAlignment: .stretch,
        children: [
          KeelLoadingBar(loading: state.loading),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                compact ? 0 : 6,
                compact ? 12 : 16,
                compact ? 0 : 6,
                24,
              ),
              children: [
                if (!compact)
                  _PendingPadding(
                    child: SettingsPaneTitle(
                      title: t.keelSectionApprovals,
                      description: t.approvalsIntro,
                    ),
                  ),
                _PendingPadding(
                  child: _ApprovalFilterRow(
                    selected: state.filter,
                    countLabel: t.approvalsCount(state.visible.length),
                    onSelect: viewmodel.select,
                  ),
                ),
                if (state.failure case final failure?)
                  _PendingPadding(child: KeelFailureText(failure: failure)),
                if (state.localError case final error?)
                  _PendingPadding(child: SettingsWarning(text: error)),
                if (!state.isSignedIn)
                  _PendingPadding(
                    child: CatalogDetailText(
                      t.approvalsSignInForOthers,
                      soft: true,
                    ),
                  ),
                if (state.visible.isEmpty)
                  KeelEmptyText(text: t.approvalsEmpty),
                ...state.groups.map(
                  (group) => _ApprovalGroupBlock(group: group, state: state),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingPadding extends StatelessWidget {
  const _PendingPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: child);
}

/// Pendientes · Permisos · Pasos · GPT, y cuántas quedan a la derecha.
class _ApprovalFilterRow extends StatelessWidget {
  const _ApprovalFilterRow({
    required this.selected,
    required this.countLabel,
    required this.onSelect,
  });

  final ApprovalFilter selected;
  final String countLabel;
  final ValueChanged<ApprovalFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...ApprovalFilter.values.map(
                (filter) => CatalogFilterChip(
                  label: filter.toLabel(t),
                  selected: filter == selected,
                  onTap: () => onSelect(filter),
                ),
              ),
            ],
          ),
        ),
        Text(
          countLabel,
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
        ),
      ],
    );
  }
}

/// Las de una máquina, bajo su nombre.
class _ApprovalGroupBlock extends StatelessWidget {
  const _ApprovalGroupBlock({required this.group, required this.state});

  final ApprovalGroup group;
  final ApprovalsState state;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: CatalogGroupHeader(
          label: group.toLabel(AppLocalizations.of(context)),
        ),
      ),
      ...group.approvals.map(
        (approval) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: ApprovalCard(
            key: ValueKey(approval.id),
            approval: approval,
            isAnswering: state.isAnswering(approval.id),
          ),
        ),
      ),
    ],
  );
}
