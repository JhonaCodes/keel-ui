import 'dart:math' as math;
import 'dart:typed_data';

import 'package:keel_ui/src/integrations/chat_elements/src/model/diff_line.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/diff_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';

/// Una corrida de líneas sin cambios que se muestra plegada: desde la línea
/// [start] del diff, [count] líneas.
typedef DiffFold = ({int start, int count});

/// Dónde cae un cambio en el archivo, como fracción 0..1 de su largo: lo que
/// dibuja el minimapa de la fila del archivo.
typedef DiffMark = ({double start, double end, DiffLineKind kind});

/// El archivo completo de un cambio, línea por línea, con lo que cambió
/// marcado, las corridas largas sin cambios ya plegadas y el minimapa.
///
/// Se arma una vez por archivo ([FileDiff.between]) y la vista solo lo lee:
/// el diff de un archivo de miles de líneas no se recalcula en cada `build`.
/// Derivado y transitorio: no lleva `copyWith` ni JSON.
class FileDiff {
  const FileDiff({
    required this.lines,
    required this.folds,
    required this.marks,
    required this.numberDigits,
    required this.longestLineLength,
  });

  /// El diff entre [before] (null si el archivo es nuevo) y [after].
  factory FileDiff.between(String? before, String after) {
    final lines = _LineDiff.between(_linesOf(before), _linesOf(after));
    final biggestNumber = lines.fold(
      0,
      (biggest, line) => math.max(biggest, line.displayNumber),
    );
    return FileDiff(
      lines: lines,
      folds: _foldsOf(lines),
      marks: _marksOf(lines),
      numberDigits: '$biggestNumber'.length,
      longestLineLength: lines.fold(
        0,
        // Un tabulador se dibuja como cuatro espacios.
        (longest, line) => math.max(
          longest,
          line.text.length + '\t'.allMatches(line.text).length * 3,
        ),
      ),
    );
  }

  /// Corridas sin cambios más largas que esto se pliegan.
  static const foldOver = 6;

  /// Líneas sin cambios que quedan a la vista alrededor de cada cambio.
  static const context = 2;

  final List<DiffLine> lines;
  final List<DiffFold> folds;
  final List<DiffMark> marks;

  /// Cuántos dígitos tiene el número de línea más grande: el ancho del canal.
  final int numberDigits;

  /// La línea más larga, en caracteres: el ancho del código sin cortar.
  final int longestLineLength;

  /// Las filas visibles, con los pliegues de [unfolded] (por su `start`)
  /// abiertos.
  List<DiffRow> rows(Set<int> unfolded) {
    final foldsByStart = {for (final fold in folds) fold.start: fold};
    final rows = <DiffRow>[];
    var index = 0;
    while (index < lines.length) {
      final fold = foldsByStart[index];
      if (fold != null && !unfolded.contains(fold.start)) {
        rows.add(
          DiffFoldRow(
            start: fold.start,
            count: fold.count,
            firstNumber: lines[index].displayNumber,
          ),
        );
        index += fold.count;
        continue;
      }
      rows.add(DiffLineRow(lines[index]));
      index++;
    }
    return rows;
  }

  /// Las líneas de un texto, sin la vacía que deja el salto final.
  static List<String> _linesOf(String? text) {
    if (text == null || text.isEmpty) return const [];
    final lines = text.replaceAll('\r\n', '\n').split('\n');
    if (lines.last.isEmpty) lines.removeLast();
    return lines;
  }

  static List<DiffFold> _foldsOf(List<DiffLine> lines) {
    final folds = <DiffFold>[];
    var index = 0;
    while (index < lines.length) {
      if (lines[index].isChange) {
        index++;
        continue;
      }
      final start = index;
      while (index < lines.length && !lines[index].isChange) {
        index++;
      }
      final length = index - start;
      if (length <= foldOver) continue;
      // El principio y el final del archivo no tienen un cambio al que darle
      // contexto: se pliegan enteros.
      final head = start == 0 ? 0 : context;
      final tail = index == lines.length ? 0 : context;
      final hidden = length - head - tail;
      if (hidden > 1) folds.add((start: start + head, count: hidden));
    }
    return folds;
  }

  static List<DiffMark> _marksOf(List<DiffLine> lines) {
    final total = lines.length;
    final marks = <DiffMark>[];
    var index = 0;
    while (index < total) {
      final kind = lines[index].kind;
      if (kind == DiffLineKind.same) {
        index++;
        continue;
      }
      final start = index;
      while (index < total && lines[index].kind == kind) {
        index++;
      }
      marks.add((start: start / total, end: index / total, kind: kind));
    }
    return marks;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileDiff &&
          _sameList(lines, other.lines) &&
          _sameList(folds, other.folds) &&
          _sameList(marks, other.marks);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(lines),
    Object.hashAll(folds),
    Object.hashAll(marks),
  );

  static bool _sameList<T>(List<T> left, List<T> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }
}

/// El diff de líneas de Myers (O(ND)): rápido cuando el cambio es chico
/// frente al archivo, que es el caso de un paso que edita código. Lo común
/// del principio y del final se recorta antes, así que un archivo de miles de
/// líneas con un cambio en el medio compara solo ese medio.
///
/// Si el medio difiere en más de [_maxEdits] operaciones, se da como un
/// bloque quitado y otro sumado: a esa altura el detalle no se lee y la
/// memoria del recorrido crece con el cuadrado de las ediciones.
class _LineDiff {
  static const _maxEdits = 1000;

  static List<DiffLine> between(List<String> before, List<String> after) {
    final shorter = math.min(before.length, after.length);
    var prefix = 0;
    while (prefix < shorter && before[prefix] == after[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < shorter - prefix &&
        before[before.length - 1 - suffix] ==
            after[after.length - 1 - suffix]) {
      suffix++;
    }

    final script = _script(
      before.sublist(prefix, before.length - suffix),
      after.sublist(prefix, after.length - suffix),
    );

    final lines = <DiffLine>[];
    var oldIndex = 0;
    var newIndex = 0;
    void addSame() {
      lines.add(
        DiffLine(
          kind: DiffLineKind.same,
          text: after[newIndex],
          oldNumber: ++oldIndex,
          newNumber: ++newIndex,
        ),
      );
    }

    for (var line = 0; line < prefix; line++) {
      addSame();
    }
    for (final kind in script) {
      switch (kind) {
        case DiffLineKind.same:
          addSame();
        case DiffLineKind.added:
          lines.add(
            DiffLine(kind: kind, text: after[newIndex], newNumber: ++newIndex),
          );
        case DiffLineKind.removed:
          lines.add(
            DiffLine(kind: kind, text: before[oldIndex], oldNumber: ++oldIndex),
          );
      }
    }
    for (var line = 0; line < suffix; line++) {
      addSame();
    }
    return lines;
  }

  /// La secuencia de operaciones que lleva de [before] a [after].
  static List<DiffLineKind> _script(List<String> before, List<String> after) {
    final n = before.length;
    final m = after.length;
    if (n == 0) return List.filled(m, DiffLineKind.added);
    if (m == 0) return List.filled(n, DiffLineKind.removed);

    // Cada línea distinta pasa a un entero: comparar enteros en el recorrido
    // en vez de cadenas.
    final ids = <String, int>{};
    final oldIds = Int32List.fromList([
      for (final line in before) ids.putIfAbsent(line, () => ids.length),
    ]);
    final newIds = Int32List.fromList([
      for (final line in after) ids.putIfAbsent(line, () => ids.length),
    ]);

    final max = n + m;
    final offset = max + 1;
    final furthest = Int32List(2 * max + 3);
    final trace = <Int32List>[];
    final limit = math.min(max, _maxEdits);

    for (var d = 0; d <= limit; d++) {
      // Solo el tramo [-d, d] de la diagonal: es lo único que se relee al
      // volver, y guardar el arreglo entero en cada paso es O(D·N).
      trace.add(
        Int32List.fromList(furthest.sublist(offset - d, offset + d + 1)),
      );
      for (var k = -d; k <= d; k += 2) {
        final goesDown =
            k == -d ||
            (k != d && furthest[offset + k - 1] < furthest[offset + k + 1]);
        var x = goesDown
            ? furthest[offset + k + 1]
            : furthest[offset + k - 1] + 1;
        var y = x - k;
        while (x < n && y < m && oldIds[x] == newIds[y]) {
          x++;
          y++;
        }
        furthest[offset + k] = x;
        if (x >= n && y >= m) return _backtrack(trace, n, m);
      }
    }
    return [
      ...List.filled(n, DiffLineKind.removed),
      ...List.filled(m, DiffLineKind.added),
    ];
  }

  static List<DiffLineKind> _backtrack(List<Int32List> trace, int n, int m) {
    final script = <DiffLineKind>[];
    var x = n;
    var y = m;
    for (var d = trace.length - 1; d > 0; d--) {
      final snapshot = trace[d];
      int at(int k) => snapshot[k + d];
      final k = x - y;
      final prevK = k == -d || (k != d && at(k - 1) < at(k + 1))
          ? k + 1
          : k - 1;
      final prevX = at(prevK);
      final prevY = prevX - prevK;
      while (x > prevX && y > prevY) {
        script.add(DiffLineKind.same);
        x--;
        y--;
      }
      script.add(x == prevX ? DiffLineKind.added : DiffLineKind.removed);
      x = prevX;
      y = prevY;
    }
    while (x > 0 && y > 0) {
      script.add(DiffLineKind.same);
      x--;
      y--;
    }
    return script.reversed.toList();
  }
}

/// La ruta de un archivo partida como la lee la fila: la carpeta en tono
/// suave y el nombre resaltado.
extension ThreadFileChangePath on ThreadFileChange {
  FileDiff toFileDiff() => FileDiff.between(before, after);

  /// «src/order/form/», con la barra final, o vacío si no hay carpeta. Una
  /// ruta absoluta se acorta a sus últimas [_shownFolders] carpetas con «…/»
  /// delante: «/Volumes/Data/NUI/…/con-app/TASKS/06-bugs/» llenaba la fila y
  /// tapaba el nombre del archivo, que es lo que importa.
  String get directory {
    final cut = path.lastIndexOf('/');
    if (cut < 0) return '';
    final folders = path.substring(0, cut).split('/')
      ..removeWhere((segment) => segment.isEmpty);
    if (folders.length <= _shownFolders) return path.substring(0, cut + 1);
    return '…/${folders.sublist(folders.length - _shownFolders).join('/')}/';
  }

  static const _shownFolders = 3;

  String get fileName => path.substring(path.lastIndexOf('/') + 1);
}

/// Los totales del encabezado de «Cambios de este paso».
extension ThreadFileChangeTotals on List<ThreadFileChange> {
  int get totalAdded => fold(0, (sum, change) => sum + change.added);

  int get totalRemoved => fold(0, (sum, change) => sum + change.removed);
}
