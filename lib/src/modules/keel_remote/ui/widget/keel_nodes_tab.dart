import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_node.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_nodes_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/workspace/viewmodel/workspace_viewmodel.dart';

/// «Nodos»: every node enrolled with the server, and which are online.
class KeelNodesTab extends StatefulWidget {
  const KeelNodesTab({super.key});

  @override
  State<KeelNodesTab> createState() => _KeelNodesTabState();
}

class _KeelNodesTabState extends State<KeelNodesTab> {
  @override
  void initState() {
    super.initState();
    KeelNodesService.instance.notifier.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<KeelNodesViewModel, KeelNodesState>(
      viewmodel: KeelNodesService.instance.notifier,
      build: (state, viewmodel, keep) {
        final now = DateTime.now();
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            KeelTabToolbar(onRefresh: viewmodel.refresh),
            KeelLoadingBar(loading: state.loading),
            Expanded(
              child: CatalogListBody(
                children: [
                  if (state.failure case final failure?)
                    KeelFailureText(failure: failure),
                  if (state.nodes.isEmpty && !state.loading)
                    KeelEmptyText(
                      text: AppLocalizations.of(context).keelApiNodesEmpty,
                    ),
                  ...state.nodes.map((node) => _NodeRow(node: node, now: now)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A node in one line: its name, kind and whether it is online; opened, the
/// projects it reported.
class _NodeRow extends StatelessWidget {
  const _NodeRow({required this.node, required this.now});

  final KeelNode node;
  final DateTime now;

  void _openChat(BuildContext context) {
    Navigator.of(context).pop();
    WorkspaceService.instance.notifier.openServerChat(node.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogRow(
      listKey: KeelRemoteLists.nodes,
      id: node.id,
      name: node.displayName,
      meta: TextSpan(text: node.statusLine(t, now)),
      leading: CatalogStatusDot(tone: node.tone),
      actions: [
        if (node.offersChat)
          CatalogTextAction(
            label: t.keelApiNodeChat,
            onPressed: () => _openChat(context),
          ),
      ],
      body: node.projects.isEmpty
          ? null
          : CatalogDetailGrid(
              entries: [
                (t.remoteProjectsLabel, CatalogChips(names: node.projects)),
              ],
            ),
    );
  }
}
