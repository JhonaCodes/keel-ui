import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';

import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';

/// Best-effort stop of this PC's node when keel-ui quits: the link stops
/// polling and reports what it can in three seconds. Closing the window only
/// hides it, and the node goes on.
///
/// Fire-and-forget on purpose, like `KeelE2eQuitHook`: a quit is not held for
/// it. Nothing depends on it finishing — which task follows what is
/// already in `tasks.json` (saved on every change), so the node resumes
/// reporting where it left off when the app opens again, and keel-api shows
/// it offline once its 30-second status reports stop.
///
/// A no-op when this PC is not a node.
abstract final class DesktopNodeQuitHook {
  static AppLifecycleListener? _quitListener;

  static void install() {
    _quitListener ??= AppLifecycleListener(
      onExitRequested: () async {
        unawaited(DesktopNodeService.instance.notifier.stopOnQuit());
        return AppExitResponse.exit;
      },
    );
  }
}
