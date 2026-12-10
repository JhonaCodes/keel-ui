import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';

/// Una tanda de llamadas seguidas, como se dibuja en el hilo: todas, o
/// plegada a las que importan cuando el paso (o el mensaje) usó muchas.
///
/// Transitorio: lo arma el ViewModel del hilo y no se serializa.
class ThreadToolRun {
  const ThreadToolRun({
    required this.rows,
    this.foldedRows = const [],
    this.foldKey = '',
  });

  final List<ThreadToolRow> rows;

  /// Lo que queda a la vista con la tanda plegada: lo que falló, lo que
  /// corre, los tests y las ediciones. Puede estar vacío: entonces la tanda
  /// plegada es solo la línea que la abre.
  final List<ThreadToolRow> foldedRows;

  /// Vacío: la tanda no se pliega. Si no, la clave con la que
  /// `ThreadFoldViewModel` la recuerda abierta.
  final String foldKey;

  bool get isFoldable => foldKey.isNotEmpty;

  /// Cuántas filas esconde la tanda plegada.
  int get hiddenCount => rows.length - foldedRows.length;

  ThreadToolRun copyWith({
    List<ThreadToolRow>? rows,
    List<ThreadToolRow>? foldedRows,
    String? foldKey,
  }) => ThreadToolRun(
    rows: rows ?? this.rows,
    foldedRows: foldedRows ?? this.foldedRows,
    foldKey: foldKey ?? this.foldKey,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadToolRun &&
          CollectionEquality.list(rows, other.rows) &&
          CollectionEquality.list(foldedRows, other.foldedRows) &&
          foldKey == other.foldKey;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(rows), Object.hashAll(foldedRows), foldKey);
}
