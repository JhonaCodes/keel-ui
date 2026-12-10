import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';

/// De dónde salen los cambios que el pie de una referencia compara con la
/// línea: los de toda la sesión, o los del mensaje (chat 1:1 y Keel AI).
enum ReferenceChangeScope { session, message }

/// Lo que una referencia del texto necesita saber de dónde se lee: contra
/// qué carpeta se resuelve, cómo se llama el repo para el pie, qué cambios
/// hubo y de qué mensaje (y de qué tramo de texto del mensaje) es.
///
/// La pone el hilo (sesión o chat) para todos sus mensajes, y cada mensaje
/// le suma su id y el tramo.
///
/// Transitorio: no se serializa.
class CodeReferenceContext {
  const CodeReferenceContext({
    required this.workingDirectory,
    this.repoLabel = '',
    this.changes = const [],
    this.changeScope = ReferenceChangeScope.session,
    this.messageId = '',
    this.partIndex = 0,
  });

  final String workingDirectory;

  /// El nombre del proyecto, para «en el repo de #proyecto». Vacío fuera de
  /// un proyecto.
  final String repoLabel;
  final List<ThreadFileChange> changes;
  final ReferenceChangeScope changeScope;
  final String messageId;

  /// Qué tramo de texto del mensaje: el mismo `código` puede estar en dos.
  final int partIndex;

  CodeReferenceContext copyWith({
    String? workingDirectory,
    String? repoLabel,
    List<ThreadFileChange>? changes,
    ReferenceChangeScope? changeScope,
    String? messageId,
    int? partIndex,
  }) => CodeReferenceContext(
    workingDirectory: workingDirectory ?? this.workingDirectory,
    repoLabel: repoLabel ?? this.repoLabel,
    changes: changes ?? this.changes,
    changeScope: changeScope ?? this.changeScope,
    messageId: messageId ?? this.messageId,
    partIndex: partIndex ?? this.partIndex,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CodeReferenceContext &&
          workingDirectory == other.workingDirectory &&
          repoLabel == other.repoLabel &&
          changeScope == other.changeScope &&
          messageId == other.messageId &&
          partIndex == other.partIndex &&
          CollectionEquality.list(changes, other.changes);

  @override
  int get hashCode => Object.hash(
    workingDirectory,
    repoLabel,
    Object.hashAll(changes),
    changeScope,
    messageId,
    partIndex,
  );
}
