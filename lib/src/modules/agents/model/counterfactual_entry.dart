import 'package:keel_ui/src/modules/agents/model/markdown_table.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence.dart';
import 'package:keel_ui/src/modules/agents/model/report_list_items.dart';

/// Un cambio de un bloque ```contrafactuales: qué se quitó a propósito,
/// qué tests lo detectaron y por qué.
///
/// Transitorio: se lee del texto del mensaje en cada dibujo y no se guarda.
class CounterfactualEntry {
  const CounterfactualEntry({
    required this.change,
    this.brokenTests = const [],
    this.breaksText = '',
    this.reason = '',
    this.restored,
  });

  /// Qué se quitó: «Quité el valor de la relación».
  final String change;

  /// Los tests que rompieron, si `rompe` los nombra entre comillas.
  final List<String> brokenTests;

  /// `rompe` tal cual, cuando no es una lista de nombres.
  final String breaksText;
  final String reason;

  /// Si se restauró el cambio. Null si el agente no lo dijo.
  final bool? restored;

  static const _changeKey = 'quite';
  static const _breaksKey = 'rompe';
  static const _reasonKey = 'porque';
  static const _restoredKey = 'restaurado';

  static const aliases = {
    'quite': _changeKey,
    'quito': _changeKey,
    'cambio': _changeKey,
    'mutacion': _changeKey,
    'removed': _changeKey,
    'rompe': _breaksKey,
    'falla': _breaksKey,
    'tests': _breaksKey,
    'breaks': _breaksKey,
    'porque': _reasonKey,
    'por_que': _reasonKey,
    'motivo': _reasonKey,
    'why': _reasonKey,
    'restaurado': _restoredKey,
    'restored': _restoredKey,
  };

  /// Un `rompe` que dice que no rompió nada.
  static const _nothing = {'nada', 'ninguno', 'ninguna', 'none', '-', '—'};

  static const _yes = {'si', 'sí', 'yes', 'true', 'ok', '✓'};

  factory CounterfactualEntry.fromFields(List<ReportFenceField> fields) {
    String value(String key) =>
        fields.where((field) => field.key == key).firstOrNull?.value ?? '';
    final breaks = switch (value(_breaksKey)) {
      final text when _nothing.contains(text.trim().toLowerCase()) => '',
      final text => text,
    };
    final names = breaks.quotedNames;
    final restored = value(_restoredKey).trim().toLowerCase();
    return CounterfactualEntry(
      change: value(_changeKey),
      brokenTests: names,
      breaksText: names.isEmpty ? breaks : '',
      reason: value(_reasonKey),
      restored: restored.isEmpty ? null : _yes.contains(restored),
    );
  }

  /// Si algún test lo detectó. Un cambio que no rompe nada es un hueco en
  /// los tests, y se muestra distinto.
  bool get isCaught => brokenTests.isNotEmpty || breaksText.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CounterfactualEntry &&
          change == other.change &&
          breaksText == other.breaksText &&
          reason == other.reason &&
          restored == other.restored &&
          brokenTests.length == other.brokenTests.length &&
          Iterable.generate(
            brokenTests.length,
          ).every((index) => brokenTests[index] == other.brokenTests[index]);

  @override
  int get hashCode => Object.hash(
    change,
    breaksText,
    reason,
    restored,
    Object.hashAll(brokenTests),
  );
}

/// El cuerpo de un ```contrafactuales leído como cambios, en orden.
extension CounterfactualFenceText on String {
  List<CounterfactualEntry> toCounterfactuals() => [
    for (final fields in toReportItems(CounterfactualEntry.aliases))
      CounterfactualEntry.fromFields(fields),
  ];
}

/// El resumen del encabezado: cuántos se restauraron.
extension CounterfactualSummary on List<CounterfactualEntry> {
  bool get allRestored =>
      isNotEmpty && every((entry) => entry.restored ?? false);

  int get notRestoredCount => where((entry) => entry.restored == false).length;
}
