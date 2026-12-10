import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_history_entry.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approvals_state.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/approvals_presentation.dart';
import 'package:keel_ui/src/modules/keel_approvals/viewmodel/approvals_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// «Historial»: lo que ya no espera, de todas las máquinas — cómo terminó,
/// quién lo decidió y cuándo.
class ApprovalsHistoryView extends StatelessWidget {
  const ApprovalsHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<ApprovalsViewModel, ApprovalsState>(
      viewmodel: ApprovalsService.instance.notifier,
      build: (state, viewmodel, keep) {
        final now = DateTime.now();
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            KeelLoadingBar(loading: state.loading),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 8),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: SettingsPaneTitle(
                      title: t.keelSectionHistory,
                      description: t.approvalsHistoryIntro,
                    ),
                  ),
                  CatalogIconAction(
                    icon: Icons.refresh,
                    tooltip: t.keelApiRefresh,
                    onPressed: viewmodel.refresh,
                  ),
                ],
              ),
            ),
            if (state.failure case final failure?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: KeelFailureText(failure: failure),
              ),
            Expanded(
              child: state.history.isEmpty
                  ? KeelEmptyText(text: t.approvalsHistoryEmpty)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                      itemCount: state.history.length,
                      itemBuilder: (context, index) =>
                          _HistoryRow(entry: state.history[index], now: now),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Una decidida en una fila: qué era, dónde, quién y cuándo, y cómo terminó.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.now});

  final ApprovalHistoryEntry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: Row(
        spacing: 10,
        children: [
          Icon(entry.category.icon, size: 16, color: AppColors.inkSoft),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 2,
              children: [
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: .w600,
                    color: AppColors.ink,
                  ),
                ),
                CatalogDetailText(entry.toMeta(t, now), soft: true),
                if (entry.message.isNotEmpty)
                  CatalogDetailText(entry.message, soft: true),
              ],
            ),
          ),
          CatalogPill(label: entry.status.toLabel(t), tone: entry.status.tone),
        ],
      ),
    );
  }
}
