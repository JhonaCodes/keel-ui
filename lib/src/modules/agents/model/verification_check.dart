import 'package:keel_ui/src/modules/agents/model/report_fence.dart';
import 'package:keel_ui/src/modules/agents/model/report_list_items.dart';
import 'package:keel_ui/src/modules/agents/model/verification_status.dart';

/// Un chequeo de un bloque ```verificacion: qué se verificó, con qué
/// comando, qué dio y cómo quedó.
///
/// Transitorio: se lee del texto del mensaje en cada dibujo y no se guarda.
class VerificationCheck {
  const VerificationCheck({
    required this.status,
    required this.label,
    this.command = '',
    this.result = '',
    this.pill = '',
    this.metrics = const [],
  });

  final VerificationStatus status;

  /// Qué se verificó: «Analizador», «Regresión del módulo order».
  final String label;
  final String command;
  final String result;

  /// La etiqueta corta de la pastilla, si el agente la eligió. Vacía: la
  /// pastilla dice el estado.
  final String pill;

  /// «1627 unit», «417 widget»: cada una se muestra con su número resaltado.
  final List<String> metrics;

  static const _statusKey = 'estado';
  static const _labelKey = 'que';
  static const _commandKey = 'comando';
  static const _resultKey = 'resultado';
  static const _pillKey = 'pastilla';
  static const _metricsKey = 'metricas';

  /// Cada forma aceptada de cada clave, ya normalizada (ver
  /// `ReportListItems.toReportKey`).
  static const aliases = {
    'estado': _statusKey,
    'status': _statusKey,
    'que': _labelKey,
    'check': _labelKey,
    'chequeo': _labelKey,
    'comando': _commandKey,
    'command': _commandKey,
    'cmd': _commandKey,
    'resultado': _resultKey,
    'result': _resultKey,
    'pastilla': _pillKey,
    'pill': _pillKey,
    'metricas': _metricsKey,
    'metrics': _metricsKey,
  };

  factory VerificationCheck.fromFields(List<ReportFenceField> fields) {
    String value(String key) =>
        fields.where((field) => field.key == key).firstOrNull?.value ?? '';
    return VerificationCheck(
      status: VerificationStatus.fromLabel(value(_statusKey)),
      label: value(_labelKey),
      command: value(_commandKey).replaceAll('`', ''),
      result: value(_resultKey),
      pill: value(_pillKey),
      metrics: value(_metricsKey)
          .split(',')
          .map((metric) => metric.trim())
          .where((metric) => metric.isNotEmpty)
          .toList(),
    );
  }

  bool get hasMetrics => metrics.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerificationCheck &&
          status == other.status &&
          label == other.label &&
          command == other.command &&
          result == other.result &&
          pill == other.pill &&
          metrics.length == other.metrics.length &&
          Iterable.generate(
            metrics.length,
          ).every((index) => metrics[index] == other.metrics[index]);

  @override
  int get hashCode => Object.hash(
    status,
    label,
    command,
    result,
    pill,
    Object.hashAll(metrics),
  );
}

/// El cuerpo de un ```verificacion leído como chequeos, en orden.
extension VerificationFenceText on String {
  List<VerificationCheck> toVerificationChecks() => [
    for (final fields in toReportItems(VerificationCheck.aliases))
      VerificationCheck.fromFields(fields),
  ];
}

/// Cuántos chequeos quedaron en cada estado: el resumen del encabezado.
extension VerificationSummary on List<VerificationCheck> {
  int countOf(VerificationStatus status) =>
      where((check) => check.status == status).length;
}
