import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_remote/model/desktop_node_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_node.dart';
import 'package:keel_ui/src/modules/keel_remote/model/live_session.dart';
import 'package:keel_ui/src/modules/keel_remote/model/remote_task.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';

/// Las claves de las listas de Keel remoto en `CatalogListService`: cada una
/// recuerda qué fila tiene abierta.
abstract final class KeelRemoteLists {
  static const nodes = 'keel-remote-nodes';
  static const sessions = 'keel-remote-sessions';
  static const tasks = 'keel-remote-tasks';
}

/// The thin line that says something is being read, without moving a pixel
/// of what is already on screen.
class KeelLoadingBar extends StatelessWidget {
  const KeelLoadingBar({super.key, required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1.5,
      child: loading ? const LinearProgressIndicator(minHeight: 1.5) : null,
    );
  }
}

/// A failure in words, in the error colour.
class KeelFailureText extends StatelessWidget {
  const KeelFailureText({super.key, required this.failure});

  final KeelApiFailure failure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        failure.message(AppLocalizations.of(context)),
        style: const TextStyle(
          color: AppColors.errInk,
          fontSize: 12.5,
          height: 1.5,
        ),
      ),
    );
  }
}

/// A short title over a group of rows.
class KeelSectionTitle extends StatelessWidget {
  const KeelSectionTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => CatalogGroupHeader(label: text);
}

/// What a tab says while nobody is signed in.
class KeelSignInFirst extends StatelessWidget {
  const KeelSignInFirst({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      child: CatalogEmpty(
        title: t.remoteDisconnected,
        body: t.keelApiSignInFirst,
      ),
    );
  }
}

/// A sentence for an empty list.
class KeelEmptyText extends StatelessWidget {
  const KeelEmptyText({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Center(
        child: Text(
          text,
          textAlign: .center,
          style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
        ),
      ),
    );
  }
}

/// The row on top of a tab: its filters, its actions and refresh.
class KeelTabToolbar extends StatelessWidget {
  const KeelTabToolbar({
    super.key,
    required this.onRefresh,
    this.leading = const <Widget>[],
    this.trailing = const <Widget>[],
  });

  final VoidCallback onRefresh;
  final List<Widget> leading;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
      child: Row(
        spacing: 8,
        children: [
          Expanded(child: Wrap(spacing: 6, runSpacing: 6, children: leading)),
          ...trailing,
          CatalogIconAction(
            icon: Icons.refresh,
            tooltip: AppLocalizations.of(context).keelApiRefresh,
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

extension KeelConnectionTone on KeelConnection {
  CatalogTone get tone => switch (this) {
    KeelConnection.connected => CatalogTone.green,
    KeelConnection.off => CatalogTone.faint,
    KeelConnection.ended => CatalogTone.red,
  };
}

extension DesktopNodeStatusTone on DesktopNodeStatus {
  CatalogTone get tone => switch (this) {
    DesktopNodeStatus.on => CatalogTone.green,
    DesktopNodeStatus.failed => CatalogTone.red,
    DesktopNodeStatus.connecting ||
    DesktopNodeStatus.disconnecting => CatalogTone.brass,
    DesktopNodeStatus.off => CatalogTone.faint,
  };
}

extension KeelNodeTone on KeelNode {
  CatalogTone get tone => online ? CatalogTone.green : CatalogTone.faint;
}

extension RemoteTaskStatusTone on RemoteTaskStatus {
  CatalogTone get tone => switch (this) {
    RemoteTaskStatus.todo => CatalogTone.neutral,
    RemoteTaskStatus.evaluating ||
    RemoteTaskStatus.inProgress => CatalogTone.brass,
    RemoteTaskStatus.paused => CatalogTone.faint,
    RemoteTaskStatus.done => CatalogTone.green,
    RemoteTaskStatus.cancelled => CatalogTone.faint,
  };
}

extension LiveSessionTone on LiveSession {
  /// Brass while it waits on you, grey once it ended, green while it runs.
  CatalogTone get tone => switch ((waitingOnYou, isFinished)) {
    (true, _) => CatalogTone.brass,
    (false, true) => CatalogTone.faint,
    (false, false) => CatalogTone.green,
  };
}
