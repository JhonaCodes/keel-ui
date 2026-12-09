import 'package:flutter/material.dart';

import 'package:keel_core/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';

/// Aplica el tamaño general de la letra a toda la ventana y escucha los
/// atajos para cambiarlo: ⌘+ (o ⌘=) agranda, ⌘− achica y ⌘0 vuelve al de
/// hoy.
///
/// Multiplica sobre la escala que ya traiga el sistema, así una preferencia
/// de accesibilidad de macOS se suma en vez de pisarse.
class AppTextScale extends StatelessWidget {
  const AppTextScale({super.key, required this.size, required this.child});

  final AppTextSize size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance.notifier;
    final media = MediaQuery.of(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(.equal, meta: true): settings.growText,
        const SingleActivator(.equal, meta: true, shift: true):
            settings.growText,
        const SingleActivator(.numpadAdd, meta: true): settings.growText,
        const SingleActivator(.minus, meta: true): settings.shrinkText,
        const SingleActivator(.numpadSubtract, meta: true): settings.shrinkText,
        const SingleActivator(.digit0, meta: true): settings.resetText,
      },
      child: MediaQuery(
        data: media.copyWith(
          textScaler: TextScaler.linear(media.textScaler.scale(1) * size.scale),
        ),
        child: child,
      ),
    );
  }
}
