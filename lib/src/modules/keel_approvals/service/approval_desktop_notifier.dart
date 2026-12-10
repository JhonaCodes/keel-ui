import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:local_notifier/local_notifier.dart';
import 'package:logger_rs/logger_rs.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:window_manager/window_manager.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_locale.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';
import 'package:keel_ui/src/modules/keel_approvals/ui/approvals_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_section_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';

/// La notificación de macOS de una aprobación nueva, cuando Keel no está al
/// frente: título «Keel · Permiso en #proyecto» y la primera línea del
/// pedido. Tocarla trae Keel al frente en la sección Keel › Aprobaciones.
///
/// Sin botones Aprobar / Denegar: `local_notifier` 0.1.6 usa en macOS
/// `NSUserNotification`, que muestra a lo sumo un botón y lo reporta como un
/// toque en la notificación, sin decir cuál; decidir desde ahí sería
/// adivinar. Se decide en la app.
class ApprovalDesktopNotifier {
  ApprovalDesktopNotifier();

  bool _ready = false;

  /// La última que se mostró: la nueva la reemplaza en el centro de
  /// notificaciones, como el aviso dentro de la app.
  LocalNotification? _shown;

  Future<void> announce(PendingApproval approval) async {
    if (!Platform.isMacOS) return;
    try {
      if (await windowManager.isFocused()) return;
      if (!_ready) {
        await localNotifier.setup(appName: 'Keel');
        _ready = true;
      }
      final t = lookupAppLocalizations(_locale);
      final notification = LocalNotification(
        title: approval.toNotificationTitle(t),
        body: approval.toNotificationBody(t),
      )..onClick = () => unawaited(_bringForward());
      final previous = _shown;
      _shown = notification;
      await previous?.destroy();
      await notification.show();
    } on PlatformException catch (error) {
      Log.w('approvals: macOS notification not shown: ${error.message}');
    } on MissingPluginException catch (error) {
      Log.w('approvals: macOS notification not shown: ${error.message}');
    }
  }

  Future<void> _bringForward() async {
    try {
      await windowManager.show();
      await windowManager.focus();
    } on PlatformException catch (error) {
      Log.w('approvals: window not brought forward: ${error.message}');
    }
    KeelSectionService.instance.notifier.openApprovals();
  }

  Locale get _locale =>
      localeForLanguageCode(SettingsService.instance.notifier.data.language) ??
      const Locale('en');
}

mixin ApprovalDesktopNotifierService {
  static final ReactiveNotifier<ApprovalDesktopNotifier> instance =
      ReactiveNotifier<ApprovalDesktopNotifier>(ApprovalDesktopNotifier.new);
}
