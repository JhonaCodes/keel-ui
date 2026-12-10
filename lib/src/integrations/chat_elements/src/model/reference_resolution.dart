import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_folder_entry.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_target.dart';

/// En qué quedó buscar una referencia en la carpeta de trabajo.
enum ReferenceResolutionStatus { pending, found, notFound }

/// Lo que se encontró para una referencia: el archivo (o los varios que
/// coinciden, para elegir), la definición de un símbolo, o el contenido de
/// un nivel de una carpeta.
///
/// Transitorio: lo arma la resolución y no se serializa.
class ReferenceResolution {
  const ReferenceResolution({
    required this.status,
    this.targets = const [],
    this.folderPath = '',
    this.entries = const [],
  });

  static const pending = ReferenceResolution(
    status: ReferenceResolutionStatus.pending,
  );
  static const notFound = ReferenceResolution(
    status: ReferenceResolutionStatus.notFound,
  );

  final ReferenceResolutionStatus status;

  /// Uno: se abre directo. Varios: primero una lista corta para elegir.
  final List<ReferenceTarget> targets;

  /// Vacía salvo en una carpeta: su ruta relativa a la carpeta de trabajo.
  final String folderPath;
  final List<ReferenceFolderEntry> entries;

  bool get isFound => status == ReferenceResolutionStatus.found;

  bool get isFolder => folderPath.isNotEmpty;

  ReferenceResolution copyWith({
    ReferenceResolutionStatus? status,
    List<ReferenceTarget>? targets,
    String? folderPath,
    List<ReferenceFolderEntry>? entries,
  }) => ReferenceResolution(
    status: status ?? this.status,
    targets: targets ?? this.targets,
    folderPath: folderPath ?? this.folderPath,
    entries: entries ?? this.entries,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceResolution &&
          status == other.status &&
          folderPath == other.folderPath &&
          CollectionEquality.list(targets, other.targets) &&
          CollectionEquality.list(entries, other.entries);

  @override
  int get hashCode => Object.hash(
    status,
    folderPath,
    Object.hashAll(targets),
    Object.hashAll(entries),
  );
}
