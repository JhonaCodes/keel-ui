import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_filter.dart';

/// Cómo dejó el usuario cada tarjeta de corrida de tests: qué filtro eligió,
/// qué archivos abrió o cerró y dónde pidió ver todo. Una entrada por
/// corrida (`TestRun.id`).
///
/// Vive fuera del widget por la misma razón que las tandas del hilo: el
/// hilo es una lista virtualizada, y una tarjeta que sale de la vista y
/// vuelve tiene que volver como la dejaron.
///
/// Estado de la vista: transitorio, no se serializa.
class TestRunViewState {
  const TestRunViewState({
    this.filters = const {},
    this.toggledFiles = const {},
    this.runsShowingAllFiles = const {},
    this.filesShowingAllTests = const {},
  });

  final Map<String, TestRunFilter> filters;

  /// Los archivos que el usuario abrió o cerró, al revés de como vienen
  /// (abiertos los que fallan, cerrados los demás).
  final Set<(String, String)> toggledFiles;
  final Set<String> runsShowingAllFiles;
  final Set<(String, String)> filesShowingAllTests;

  TestRunFilter filterOf(String runId) => filters[runId] ?? TestRunFilter.all;

  bool isToggled(String runId, String file) =>
      toggledFiles.contains((runId, file));

  bool isShowingAllFiles(String runId) => runsShowingAllFiles.contains(runId);

  bool isShowingAllTests(String runId, String file) =>
      filesShowingAllTests.contains((runId, file));

  TestRunViewState withFilter(String runId, TestRunFilter filter) =>
      copyWith(filters: {...filters, runId: filter});

  TestRunViewState withFileToggled(String runId, String file) => copyWith(
    toggledFiles: isToggled(runId, file)
        ? ({...toggledFiles}..remove((runId, file)))
        : {...toggledFiles, (runId, file)},
  );

  TestRunViewState showingAllFiles(String runId) =>
      copyWith(runsShowingAllFiles: {...runsShowingAllFiles, runId});

  TestRunViewState showingAllTests(String runId, String file) =>
      copyWith(filesShowingAllTests: {...filesShowingAllTests, (runId, file)});

  TestRunViewState copyWith({
    Map<String, TestRunFilter>? filters,
    Set<(String, String)>? toggledFiles,
    Set<String>? runsShowingAllFiles,
    Set<(String, String)>? filesShowingAllTests,
  }) => TestRunViewState(
    filters: filters ?? this.filters,
    toggledFiles: toggledFiles ?? this.toggledFiles,
    runsShowingAllFiles: runsShowingAllFiles ?? this.runsShowingAllFiles,
    filesShowingAllTests: filesShowingAllTests ?? this.filesShowingAllTests,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TestRunViewState &&
          filters.length == other.filters.length &&
          filters.entries.every(
            (entry) => other.filters[entry.key] == entry.value,
          ) &&
          _sameSet(toggledFiles, other.toggledFiles) &&
          _sameSet(runsShowingAllFiles, other.runsShowingAllFiles) &&
          _sameSet(filesShowingAllTests, other.filesShowingAllTests);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(
      filters.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    Object.hashAllUnordered(toggledFiles),
    Object.hashAllUnordered(runsShowingAllFiles),
    Object.hashAllUnordered(filesShowingAllTests),
  );

  static bool _sameSet<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);
}
