import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_nodes_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// Asks where a ticket launch runs: a node online now that takes work, a
/// server or a PC, with none chosen beforehand. Null when the person closes
/// it without choosing: then nothing is launched.
Future<String?> chooseTicketDestination(BuildContext context) {
  KeelNodesService.instance.notifier.refresh();
  return showDialog<String>(
    context: context,
    builder: (context) => const KeelTicketDestinationDialog(),
  );
}

/// The online nodes that take work, one tap each.
class KeelTicketDestinationDialog extends StatelessWidget {
  const KeelTicketDestinationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<KeelNodesViewModel, KeelNodesState>(
      viewmodel: KeelNodesService.instance.notifier,
      build: (nodes, viewmodel, keep) => SimpleDialog(
        title: Text(t.keelTicketsDestinationTitle),
        children: [
          KeelLoadingBar(loading: nodes.loading),
          if (nodes.failure case final failure?)
            KeelFailureText(failure: failure),
          if (nodes.offersNoDestination)
            SettingsWarning(text: t.keelApiTaskNoOnlineNodes),
          ...nodes.onlineWorkers.map(
            (node) => SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(node.id),
              child: Text(node.choiceLabel),
            ),
          ),
        ],
      ),
    );
  }
}

extension on KeelNodesState {
  /// Read, and no node online now takes work.
  bool get offersNoDestination => onlineWorkers.isEmpty && !loading;
}
