import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/model/desktop_node_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/screen/node_pairing_panel.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// «Esta PC como nodo»: connecting this PC to the Keel API as a node — with
/// the person's session, or with a code from the Keel app — how its link is
/// doing, and the way out.
class DesktopNodeCard extends StatelessWidget {
  const DesktopNodeCard({
    super.key,
    required this.signedIn,
    required this.origin,
  });

  /// Connecting with the session takes it; connecting with a code and
  /// disconnecting do not.
  final bool signedIn;

  /// The server a code is first offered for: the account's.
  final String origin;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<DesktopNodeViewModel, DesktopNodeState>(
      viewmodel: DesktopNodeService.instance.notifier,
      build: (node, viewmodel, keep) {
        final t = AppLocalizations.of(context);
        return SettingsCard(
          busy: node.isBusy,
          children: [
            SettingsStatusHeader(
              headline: t.keelThisPcTitle,
              lines: [if (!node.isOn) t.keelThisPcIntro],
              pill: CatalogPill(
                label: node.status.label(t),
                tone: node.status.tone,
              ),
              actions: [
                _NodeActions(
                  node: node,
                  signedIn: signedIn,
                  origin: origin,
                  viewmodel: viewmodel,
                ),
              ],
            ),
            if (node.isOn) _NodeDetails(node: node),
            if (node.problem case final problem?)
              SettingsCardBody(
                child: SettingsWarning(text: problem.message(t)),
              ),
            if (node.failure case final failure?)
              SettingsCardBody(
                child: SettingsWarning(text: failure.message(t)),
              ),
          ],
        );
      },
    );
  }
}

/// The node's id, its last calls, the tasks it took, whether Keel AI runs
/// on it and its recent lines. Its sessions with «Aceptar todo» on are in
/// the Keel section's «Reglas de aprobación».
class _NodeDetails extends StatelessWidget {
  const _NodeDetails({required this.node});

  final DesktopNodeState node;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsFactRow(label: t.remoteNodeIdLabel, value: node.nodeId),
        SettingsFactRow(
          label: t.remoteLastPollLabel,
          value: node.pollText(t, now),
        ),
        SettingsFactRow(
          label: t.remoteLastReportLabel,
          value: node.reportText(t, now),
        ),
        SettingsFactRow(
          label: t.remoteTasksTakenLabel,
          value: '${node.tasksTaken}',
        ),
        SettingsFactRow(label: t.remoteKeelAiLabel, value: node.keelAiText(t)),
        if (node.recent.isNotEmpty)
          SettingsCardBody(
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 2,
              children: [
                CatalogDetailText(t.keelThisPcRecent, soft: true),
                ...node.recent.map((line) => _NodeLogRow(line: line, now: now)),
              ],
            ),
          ),
      ],
    );
  }
}

/// One of the link's recent lines, in the error colour when it is one.
class _NodeLogRow extends StatelessWidget {
  const _NodeLogRow({required this.line, required this.now});

  final DesktopNodeLogLine line;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Text(
      line.line(now),
      maxLines: 2,
      overflow: .ellipsis,
      style: TextStyle(
        fontSize: 11,
        height: 1.5,
        color: line.isError ? AppColors.errInk : AppColors.inkSoft,
      ),
    );
  }
}

/// What went wrong on this PC's side, in the error colour.
class DesktopNodeProblemLine extends StatelessWidget {
  const DesktopNodeProblemLine({super.key, required this.problem});

  final DesktopNodeProblem problem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        problem.message(AppLocalizations.of(context)),
        style: const TextStyle(color: AppColors.errInk, fontSize: 12.5),
      ),
    );
  }
}

/// «Conectar con un código» and «Conectar esta PC como nodo», or
/// «Desconectar» once it is one.
class _NodeActions extends StatelessWidget {
  const _NodeActions({
    required this.node,
    required this.signedIn,
    required this.origin,
    required this.viewmodel,
  });

  final DesktopNodeState node;
  final bool signedIn;
  final String origin;
  final DesktopNodeViewModel viewmodel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Wrap(
      alignment: .end,
      spacing: 6,
      runSpacing: 6,
      children: switch (node.offersDisconnect) {
        true => [
          CatalogTextAction(
            label: t.keelThisPcDisconnect,
            onPressed: node.canDisconnect ? viewmodel.disconnect : null,
          ),
        ],
        false => [
          CatalogTextAction(
            label: t.keelThisPcPairOpen,
            onPressed: node.canConnect
                ? () => openNodePairingPanel(context, origin: origin)
                : null,
          ),
          CatalogTextAction(
            label: t.keelThisPcConnect,
            primary: true,
            onPressed: signedIn && node.canConnect ? viewmodel.connect : null,
          ),
        ],
      },
    );
  }
}
