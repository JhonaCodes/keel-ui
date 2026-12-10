/// Cómo se leen las aprobaciones en pantalla y en el aviso de macOS: cada
/// palabra sale de los ARB y cada decisión de redacción vive acá, no en un
/// `build()`.
library;

import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_action.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_category.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_filter.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_group.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_history_entry.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_route.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_status.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';

extension ApprovalCategoryText on ApprovalCategory {
  String toLabel(AppLocalizations t) => switch (this) {
    ApprovalCategory.permission => t.approvalsCategoryPermission,
    ApprovalCategory.step => t.approvalsCategoryStep,
    ApprovalCategory.gpt => t.approvalsCategoryGpt,
    ApprovalCategory.other => t.approvalsCategoryOther,
  };

  IconData get icon => switch (this) {
    ApprovalCategory.permission => Icons.lock_open_rounded,
    ApprovalCategory.step => Icons.fact_check_outlined,
    ApprovalCategory.gpt => Icons.auto_awesome_outlined,
    ApprovalCategory.other => Icons.help_outline_rounded,
  };
}

extension ApprovalFilterText on ApprovalFilter {
  String toLabel(AppLocalizations t) => switch (this) {
    ApprovalFilter.pending => t.approvalsFilterPending,
    ApprovalFilter.permissions => t.approvalsFilterPermissions,
    ApprovalFilter.steps => t.approvalsFilterSteps,
    ApprovalFilter.gpt => t.approvalsFilterGpt,
  };
}

extension ApprovalActionText on ApprovalAction {
  String toLabel(AppLocalizations t) => switch (this) {
    ApprovalAction.deny => t.approvalsActionDeny,
    ApprovalAction.approve => t.approvalsActionApprove,
    ApprovalAction.approveOnce => t.approvalsActionOnce,
    ApprovalAction.approveSession => t.approvalsActionSession,
    ApprovalAction.approveAgent => t.approvalsActionAgent,
    ApprovalAction.approveAlways => t.approvalsActionAlways,
    ApprovalAction.grantRead => t.approvalsActionRead,
    ApprovalAction.grantReadWrite => t.approvalsActionReadWrite,
  };
}

extension ApprovalStatusText on ApprovalStatus {
  String toLabel(AppLocalizations t) => switch (this) {
    ApprovalStatus.pending => t.approvalStatusPending,
    ApprovalStatus.deciding => t.approvalStatusDeciding,
    ApprovalStatus.approved => t.approvalStatusApproved,
    ApprovalStatus.denied => t.approvalStatusDenied,
    ApprovalStatus.failed => t.approvalStatusFailed,
    ApprovalStatus.resolvedElsewhere => t.approvalStatusResolvedElsewhere,
  };

  CatalogTone get tone => switch (this) {
    ApprovalStatus.approved => CatalogTone.green,
    ApprovalStatus.denied || ApprovalStatus.failed => CatalogTone.red,
    ApprovalStatus.pending || ApprovalStatus.deciding => CatalogTone.brass,
    ApprovalStatus.resolvedElsewhere => CatalogTone.faint,
  };
}

extension PendingApprovalText on PendingApproval {
  /// «Permiso · #con-app: Bash» para una de esta máquina; la de keel-api ya
  /// viene redactada así por su nodo.
  String toHeadline(AppLocalizations t) => switch (this) {
    PendingApproval(route: ApprovalRoute.gptAccess) => t.approvalsGptHeadline(
      title,
    ),
    PendingApproval(isLocal: true, :final project) when project.isNotEmpty =>
      t.approvalsLocalHeadline(category.toLabel(t), project, title),
    _ => title,
  };

  /// «sesión «Ticket CON-2796» · implementador · hace 1 min».
  String toMeta(AppLocalizations t) => [
    if (sessionTitle.isNotEmpty) t.approvalsMetaSession(sessionTitle),
    if (agent.isNotEmpty) agent,
    createdAt.toElapsed(t),
  ].join(' · ');

  /// «Keel · Permiso en #con-app», el título del aviso de macOS.
  String toNotificationTitle(AppLocalizations t) => project.isEmpty
      ? t.approvalsNotificationTitleMachine(category.toLabel(t), machine)
      : t.approvalsNotificationTitle(category.toLabel(t), project);

  /// La primera línea de lo que pide.
  String toNotificationBody(AppLocalizations t) =>
      (text.trim().isEmpty ? toHeadline(t) : text).trim().split('\n').first;

  /// El botón resaltado: el sí más amplio, el último.
  bool isPrimary(ApprovalAction action) =>
      action.approves && action == actions.last;
}

extension ApprovalGroupText on ApprovalGroup {
  String toLabel(AppLocalizations t) =>
      isLocal ? t.approvalsThisMachineGroup(machine) : machine;
}

extension ApprovalHistoryEntryText on ApprovalHistoryEntry {
  /// «hp-server · decidió jhonacode · 09/12 18:42».
  String toMeta(AppLocalizations t, DateTime now) => [
    machine,
    if (decidedBy.isNotEmpty)
      t.approvalsHistoryDecidedBy(decidedBy)
    else if (status == ApprovalStatus.resolvedElsewhere)
      t.approvalsHistoryOnMachine,
    (endedAt ?? createdAt).stamp(now),
  ].join(' · ');
}
