import 'dart:math' as math;

import 'package:keel_core/modules/agents/model/test_run/test_case.dart';
import 'package:keel_core/modules/agents/model/test_run/test_case_status.dart';
import 'package:keel_core/modules/agents/model/test_run/test_run.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/test_file_group.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_filter.dart';

/// Lo que la tarjeta de una corrida muestra, calculado de la corrida: los
/// archivos con sus tests según el filtro, la barra y los contadores.
extension TestRunView on TestRun {
  /// Cuántos archivos se ven antes de «+ N archivos más».
  static const visibleFiles = 8;

  /// Cuántos tests de un archivo abierto se ven antes de «+ N tests más».
  static const visibleTestsPerFile = 40;

  /// El total que se usa para la barra: el anunciado, o lo que se conoce.
  int get knownTotal =>
      totalCount ?? passedCount + failedCount + skippedCount + runningCount;

  /// Las tres partes de la barra (pasan, fallan, corren) como fracción del
  /// total. Lo que falta hasta 1 es lo que está en cola (o se omitió).
  ({double passed, double failed, double running}) get barFractions {
    final total = knownTotal;
    if (total == 0) return (passed: 0, failed: 0, running: 0);
    return (
      passed: passedCount / total,
      failed: failedCount / total,
      running: runningCount / total,
    );
  }

  /// El ancho mínimo de la parte roja de la barra: una falla en 1600 tests
  /// tiene que verse.
  static const minFailedWidth = 3.0;

  /// Los anchos de la barra para un ancho total [width].
  ({double passed, double failed, double running}) barWidths(double width) {
    final fractions = barFractions;
    final failed = failedCount > 0
        ? math.max(minFailedWidth, fractions.failed * width).clamp(0.0, width)
        : 0.0;
    final passed = (fractions.passed * width).clamp(0.0, width - failed);
    final running = (fractions.running * width).clamp(
      0.0,
      width - failed - passed,
    );
    return (passed: passed, failed: failed, running: running);
  }

  /// Cuánto lleva corriendo a [now], o cuánto tardó si ya terminó.
  int elapsedMs(DateTime now) =>
      (finishedAt ?? now).difference(startedAt).inMilliseconds;

  /// Lo que acompaña a «Corriendo tests»: «test/order · 1627».
  String get liveSubtitle => [
    targetLabel,
    ?totalCount?.toString(),
  ].where((part) => part.isNotEmpty).join(' · ');

  /// Cuántos tests entran en [filter], para la ficha del filtro.
  int countFor(TestRunFilter filter) => switch (filter) {
    TestRunFilter.all => tests.length,
    TestRunFilter.failed => failedCount,
    TestRunFilter.passed => passedCount,
  };

  /// Qué corre el comando: sus argumentos que parecen rutas —«test/order»—.
  /// Vacío si no nombra ninguna.
  String get targetLabel => command
      .split(RegExp(r'\s+'))
      .where(
        (token) =>
            !token.startsWith('-') &&
            !token.contains(':') &&
            !token.contains(r'$') &&
            (token.contains('/') || _testFile.hasMatch(token)),
      )
      .join(' ');

  static final _testFile = RegExp(
    r'(_test\.dart|\.(test|spec)\.[jt]sx?|\.py)$',
  );

  /// Los archivos para [filter], en el orden en que se muestran: primero
  /// los que tienen fallas, después el resto en el orden en que corrieron.
  /// Con la corrida terminada, adentro de cada archivo los que fallan van
  /// primero. Un archivo que el filtro deja vacío no aparece.
  List<TestFileGroup> fileGroups(TestRunFilter filter) {
    final byFile = <String, List<TestCase>>{};
    for (final test in tests) {
      byFile.putIfAbsent(test.file, () => []).add(test);
    }
    final groups = [
      for (final MapEntry(key: file, value: fileTests) in byFile.entries)
        if (_groupOf(file, fileTests, filter) case final TestFileGroup group
            when group.tests.isNotEmpty)
          group,
    ];
    return [
      ...groups.where((group) => group.hasFailures),
      ...groups.where((group) => !group.hasFailures),
    ];
  }

  TestFileGroup _groupOf(
    String file,
    List<TestCase> fileTests,
    TestRunFilter filter,
  ) {
    bool passes(TestCase test) => switch (filter) {
      TestRunFilter.all => true,
      TestRunFilter.failed => test.status == TestCaseStatus.failed,
      TestRunFilter.passed => test.status == TestCaseStatus.passed,
    };
    final shown = fileTests.where(passes).toList();
    final ordered = isRunning
        ? shown
        : [
            ...shown.where((test) => test.status == TestCaseStatus.failed),
            ...shown.where((test) => test.status != TestCaseStatus.failed),
          ];
    final durations = fileTests.map((test) => test.durationMs).toList();
    return TestFileGroup(
      file: file,
      tests: ordered,
      passedCount: fileTests
          .where((test) => test.status == TestCaseStatus.passed)
          .length,
      failedCount: fileTests
          .where((test) => test.status == TestCaseStatus.failed)
          .length,
      totalCount: fileTests.length,
      durationMs: durations.contains(null) || fileTests.any(_isRunning)
          ? null
          : durations.fold<int>(0, (sum, duration) => sum + (duration ?? 0)),
    );
  }

  static bool _isRunning(TestCase test) => !test.isFinished;
}

/// Cómo se muestra un archivo de la corrida.
extension TestFileGroupView on TestFileGroup {
  /// Abiertos de entrada: los que tienen fallas, y el único archivo de una
  /// corrida de uno solo. [toggled] es si el usuario lo cambió.
  bool isOpen({required bool toggled, required int groupCount}) =>
      (hasFailures || groupCount == 1) != toggled;

  /// Los tests que se ven del archivo abierto.
  List<TestCase> visibleTests({required bool showAll}) =>
      showAll ? tests : tests.take(TestRunView.visibleTestsPerFile).toList();

  int hiddenTestCount({required bool showAll}) =>
      tests.length - visibleTests(showAll: showAll).length;
}

/// Los archivos que se ven de la corrida.
extension TestFileGroupsView on List<TestFileGroup> {
  List<TestFileGroup> visible({required bool showAll}) =>
      showAll ? this : take(TestRunView.visibleFiles).toList();

  int hiddenCount({required bool showAll}) =>
      length - visible(showAll: showAll).length;
}

/// Un test que falló, contado para copiar y pegar en otro lado.
extension TestFailureReport on TestCase {
  /// `archivo:línea`, o solo el archivo si no hay línea.
  String get location => switch (line) {
    final int known => '$file:$known',
    null => file,
  };

  /// El fallo entero: el nombre, dónde está, el mensaje, la pila completa
  /// (no solo el primer marco que se muestra) y lo que imprimió.
  String toFailureReport() => [
    name,
    location,
    error,
    stackTrace,
    output,
  ].map((part) => part.trim()).where((part) => part.isNotEmpty).join('\n\n');
}
