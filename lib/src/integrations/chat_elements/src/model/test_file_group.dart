import 'package:keel_core/modules/agents/model/test_run/test_case.dart';

/// Los tests de un archivo de una corrida, ya filtrados y en el orden en que
/// se muestran, con los contadores del archivo entero (sin filtrar).
///
/// Transitorio: se calcula de la corrida en cada dibujo y no se guarda.
class TestFileGroup {
  const TestFileGroup({
    required this.file,
    required this.tests,
    required this.passedCount,
    required this.failedCount,
    required this.totalCount,
    this.durationMs,
  });

  final String file;

  /// Los que pasan el filtro, en orden de muestra.
  final List<TestCase> tests;
  final int passedCount;
  final int failedCount;

  /// Todos los tests del archivo que se conocen, pasen o no el filtro.
  final int totalCount;

  /// La suma de lo que tardaron, si todos terminaron.
  final int? durationMs;

  bool get hasFailures => failedCount > 0;

  bool get isAllPassed => passedCount == totalCount && totalCount > 0;

  TestFileGroup copyWith({
    String? file,
    List<TestCase>? tests,
    int? passedCount,
    int? failedCount,
    int? totalCount,
    int? durationMs,
  }) => TestFileGroup(
    file: file ?? this.file,
    tests: tests ?? this.tests,
    passedCount: passedCount ?? this.passedCount,
    failedCount: failedCount ?? this.failedCount,
    totalCount: totalCount ?? this.totalCount,
    durationMs: durationMs ?? this.durationMs,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TestFileGroup &&
          file == other.file &&
          passedCount == other.passedCount &&
          failedCount == other.failedCount &&
          totalCount == other.totalCount &&
          durationMs == other.durationMs &&
          tests.length == other.tests.length &&
          Iterable.generate(
            tests.length,
          ).every((index) => tests[index] == other.tests[index]);

  @override
  int get hashCode => Object.hash(
    file,
    passedCount,
    failedCount,
    totalCount,
    durationMs,
    Object.hashAll(tests),
  );
}
