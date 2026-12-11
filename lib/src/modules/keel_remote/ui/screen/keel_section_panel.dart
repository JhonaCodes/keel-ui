import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/view/approvals_history_view.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/view/approvals_pending_view.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_section_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_section_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/view/server_chat_view.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/approval_rules_view.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/desktop_node_card.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_account_tab.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_nodes_tab.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_section_menu.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_sessions_tab.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_tasks_tab.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_section_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_tickets/ui/view/keel_tickets_view.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// Abre la sección Keel desde la barra lateral: un panel a la derecha, en
/// dos columnas como Ajustes, con la conversación detrás.
Future<void> openKeelSection(BuildContext context) =>
    showFormPanel<void>(context, width: 900, child: const KeelSectionPanel());

/// Todo Keel remoto en un lugar: las aprobaciones de todas las máquinas y su
/// historial, la conexión y las máquinas, el trabajo remoto y las reglas de
/// aprobación de esta máquina.
class KeelSectionPanel extends StatelessWidget {
  const KeelSectionPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(
        title: t.keelSectionTitle,
        actions: const [_KeelConnectionPill()],
      ),
      body: ReactiveViewModelBuilder<KeelSectionViewModel, KeelSectionState>(
        viewmodel: KeelSectionService.instance.notifier,
        build: (navigation, viewmodel, keep) => Row(
          crossAxisAlignment: .stretch,
          children: [
            KeelSectionMenu(state: navigation, onSelect: viewmodel.select),
            Expanded(child: _KeelSectionPane(section: navigation.section)),
          ],
        ),
      ),
    );
  }
}

/// «● conectado · api.jhonacode.com».
class _KeelConnectionPill extends StatelessWidget {
  const _KeelConnectionPill();

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<KeelAccountViewModel, KeelAccountState>(
        viewmodel: KeelAccountService.instance.notifier,
        build: (account, viewmodel, keep) => CatalogPill(
          label: account.toSectionPill(AppLocalizations.of(context)),
          tone: account.connection.tone,
        ),
      );
}

/// La parte abierta, a la derecha del menú. Lo que vive en keel-api pide
/// iniciar sesión primero; lo de esta máquina se ve siempre.
class _KeelSectionPane extends StatelessWidget {
  const _KeelSectionPane({required this.section});

  final KeelSection section;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<KeelAccountViewModel, KeelAccountState>(
        viewmodel: KeelAccountService.instance.notifier,
        build: (account, viewmodel, keep) => switch ((
          section,
          account.isSignedIn,
        )) {
          (KeelSection(needsSignIn: true), false) => const KeelSignInFirst(),
          (KeelSection.approvals, _) => const ApprovalsPendingView(),
          (KeelSection.history, _) => const ApprovalsHistoryView(),
          (KeelSection.connection, _) => const KeelAccountTab(),
          (KeelSection.thisMachine, _) => _ThisMachinePane(account: account),
          (KeelSection.machines, _) => const KeelNodesTab(),
          (KeelSection.tickets, _) => const KeelTicketsView(),
          (KeelSection.remoteSessions, _) => const KeelSessionsTab(),
          (KeelSection.tasks, _) => const KeelTasksTab(),
          (KeelSection.serverChat, _) => const ServerChatView(),
          (KeelSection.approvalRules, _) => const ApprovalRulesView(),
        },
      );
}

/// «Esta máquina»: esta PC como nodo de keel-api.
class _ThisMachinePane extends StatelessWidget {
  const _ThisMachinePane({required this.account});

  final KeelAccountState account;

  @override
  Widget build(BuildContext context) => SettingsPane(
    title: AppLocalizations.of(context).keelSectionThisMachine,
    children: [
      DesktopNodeCard(signedIn: account.isSignedIn, origin: account.origin),
    ],
  );
}
