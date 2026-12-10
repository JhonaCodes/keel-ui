import 'package:keel_ui/l10n/generated/app_localizations.dart';

/// Hace cuánto, en las unidades en que uno lo piensa: «recién», «hace 5 min»,
/// «hace 3 h», «hace 2 d». Lo usan las listas de catálogo para la línea de
/// datos (la última prueba de una integración, un candado, una corrida, un
/// requerimiento).
extension CatalogElapsed on DateTime {
  String toElapsed(AppLocalizations t) {
    final elapsed = DateTime.now().difference(this);
    return switch (elapsed) {
      Duration(inMinutes: < 1) => t.elapsedNow,
      Duration(inMinutes: final minutes) when minutes < 60 => t.elapsedMinutes(
        minutes,
      ),
      Duration(inHours: final hours) when hours < 24 => t.elapsedHours(hours),
      Duration(:final inDays) => t.elapsedDays(inDays),
    };
  }
}
