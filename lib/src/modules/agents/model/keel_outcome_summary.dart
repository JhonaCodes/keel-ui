import 'package:keel_core/modules/projects/model/turn_outcome_report.dart';

/// Cómo se lee de un vistazo el cierre de un turno.
enum KeelOutcomeTone { positive, negative, attention, neutral }

/// Lo que la píldora de cierre de un paso necesita del bloque
/// ```keel-outcome: el veredicto (o el estado, si no hay veredicto), su tono
/// y cuántas líneas trae.
///
/// El bloque se parsea con el mismo lector que usa el motor, así que la
/// píldora nunca dice algo distinto de lo que el motor entendió.
class KeelOutcomeSummary {
  const KeelOutcomeSummary({
    required this.verdict,
    required this.status,
    required this.lineCount,
    required this.report,
    required this.raw,
  });

  /// [code] es el cuerpo del bloque, sin las cercas.
  factory KeelOutcomeSummary.from(String code) {
    final report = parseKeelOutcome('```keel-outcome\n$code\n```');
    return KeelOutcomeSummary(
      verdict: report?.verdict,
      status: report?.status,
      lineCount: code.trim().split('\n').length,
      report: report,
      raw: code.trim(),
    );
  }

  /// Si un bloque de código es el cierre de un paso, por su cerca.
  static bool isOutcomeFence(String fenceName) =>
      fenceName.trim().toLowerCase() == 'keel-outcome';

  final TurnVerdict? verdict;

  /// Null cuando el bloque no trae un estado válido: la píldora queda en
  /// «Step result» a secas.
  final TurnOutcomeStatus? status;
  final int lineCount;

  /// El cierre entero, como lo entendió el motor. Null si el bloque no se
  /// pudo leer: el panel muestra entonces el texto tal cual.
  final TurnOutcomeReport? report;

  /// El bloque original, para copiarlo.
  final String raw;

  /// Los artefactos como lista: el bloque los trae en una sola línea
  /// separados por comas.
  List<String> get artifacts => [
    for (final entry in (report?.artifacts ?? '').split(RegExp(r'[,\n]')))
      if (entry.trim().isNotEmpty) entry.trim(),
  ];

  /// Los archivos que el paso tocó, sin repetir los que también son
  /// artefactos.
  List<String> get files => [
    for (final file in report?.files ?? const <String>[])
      if (!artifacts.contains(file.trim())) file.trim(),
  ];

  KeelOutcomeTone get tone => switch ((verdict, status)) {
    (TurnVerdict.go, _) => KeelOutcomeTone.positive,
    (TurnVerdict.noGo, _) => KeelOutcomeTone.negative,
    (null, TurnOutcomeStatus.done) => KeelOutcomeTone.positive,
    (null, TurnOutcomeStatus.failed || TurnOutcomeStatus.blocked) =>
      KeelOutcomeTone.negative,
    (null, TurnOutcomeStatus.needsUser || TurnOutcomeStatus.needsPermission) =>
      KeelOutcomeTone.attention,
    (null, TurnOutcomeStatus.inProgress || null) => KeelOutcomeTone.neutral,
  };
}
