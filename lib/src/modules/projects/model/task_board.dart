import 'package:keel_core/integrations/roadmap/roadmap_reading.dart';
import 'package:keel_core/shared/collection_equality.dart';

/// Una tarea de TASKS/ lista para la vista de Estado. Transitorio: se arma en
/// cada lectura y no se guarda.
class TaskBoardRow {
  const TaskBoardRow({
    required this.path,
    required this.title,
    required this.fileName,
    required this.state,
    required this.workingHandle,
    required this.openBlockers,
  });

  final String path;
  final String title;
  final String fileName;
  final RoadmapState state;

  /// Quién la está trabajando ahora; vacío si nadie.
  final String workingHandle;

  /// Lo que la traba: cada bloqueante abierto con su motivo, y `broken`
  /// cuando apunta a una tarea que no existe o es ambigua.
  final List<TaskBoardBlocker> openBlockers;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskBoardRow &&
          path == other.path &&
          title == other.title &&
          fileName == other.fileName &&
          state == other.state &&
          workingHandle == other.workingHandle &&
          CollectionEquality.list(openBlockers, other.openBlockers);

  @override
  int get hashCode => Object.hash(
    path,
    title,
    fileName,
    state,
    workingHandle,
    Object.hashAll(openBlockers),
  );
}

/// Un bloqueante abierto de una tarea, listo para mostrar.
typedef TaskBoardBlocker = ({String reference, String detail, bool broken});

/// Un grupo de TASKS/ (una carpeta), con su avance contado sobre TODAS sus
/// tareas aunque el filtro muestre solo algunas.
class TaskBoardGroup {
  const TaskBoardGroup({
    required this.folder,
    required this.rows,
    required this.done,
    required this.total,
  });

  final String folder;
  final List<TaskBoardRow> rows;
  final int done;
  final int total;

  double get share => total == 0 ? 0 : done / total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskBoardGroup &&
          folder == other.folder &&
          CollectionEquality.list(rows, other.rows) &&
          done == other.done &&
          total == other.total;

  @override
  int get hashCode => Object.hash(folder, Object.hashAll(rows), done, total);
}
