import 'package:keel_ui/src/integrations/chat_elements/src/model/diff_line.dart';

/// Una fila visible del archivo abierto: una línea, o una corrida de líneas
/// sin cambios plegada en «… N líneas sin cambios · mostrar».
sealed class DiffRow {
  const DiffRow();
}

final class DiffLineRow extends DiffRow {
  const DiffLineRow(this.line);

  final DiffLine line;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DiffLineRow && line == other.line;

  @override
  int get hashCode => line.hashCode;
}

/// Las líneas [start] a [start] + [count] del diff, plegadas. [firstNumber]
/// es el número de la primera línea escondida, el que va en el canal.
final class DiffFoldRow extends DiffRow {
  const DiffFoldRow({
    required this.start,
    required this.count,
    required this.firstNumber,
  });

  final int start;
  final int count;
  final int firstNumber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiffFoldRow &&
          start == other.start &&
          count == other.count &&
          firstNumber == other.firstNumber;

  @override
  int get hashCode => Object.hash(start, count, firstNumber);
}
