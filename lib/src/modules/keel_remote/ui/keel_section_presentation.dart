/// Cómo se lee la sección Keel: el nombre de cada parte del menú, lo que
/// avisa al lado y la pastilla de la conexión del encabezado.
library;

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';

extension KeelSectionText on KeelSection {
  String toLabel(AppLocalizations t) => switch (this) {
    KeelSection.approvals => t.keelSectionApprovals,
    KeelSection.history => t.keelSectionHistory,
    KeelSection.connection => t.keelSectionConnection,
    KeelSection.thisMachine => t.keelSectionThisMachine,
    KeelSection.machines => t.keelSectionMachines,
    KeelSection.tickets => t.keelSectionTickets,
    KeelSection.remoteSessions => t.keelSectionRemoteSessions,
    KeelSection.tasks => t.keelSectionTasks,
    KeelSection.serverChat => t.keelSectionServerChat,
    KeelSection.approvalRules => t.keelSectionApprovalRules,
  };
}

extension KeelSectionStateText on KeelSectionState {
  /// Lo que el menú dice al lado de [section], o null si no hay nada.
  String? badgeFor(KeelSection section, AppLocalizations t) =>
      switch (section) {
        KeelSection.approvals =>
          pendingApprovals > 0 ? '$pendingApprovals' : null,
        KeelSection.thisMachine => isNodeOn ? t.keelSectionNodeActive : null,
        KeelSection.machines => machines > 0 ? '$machines' : null,
        KeelSection.history ||
        KeelSection.connection ||
        KeelSection.tickets ||
        KeelSection.remoteSessions ||
        KeelSection.tasks ||
        KeelSection.serverChat ||
        KeelSection.approvalRules => null,
      };

  /// El aviso de [section] pide atención (va en latón): aprobaciones
  /// esperando.
  bool isAlert(KeelSection section) =>
      section == KeelSection.approvals && pendingApprovals > 0;
}

extension KeelAccountSectionText on KeelAccountState {
  /// «conectado · api.jhonacode.com»; sin servidor cuando no hay sesión.
  String toSectionPill(AppLocalizations t) => isSignedIn
      ? t.keelSectionPill(connection.pillLabel(t), host)
      : connection.pillLabel(t);
}
