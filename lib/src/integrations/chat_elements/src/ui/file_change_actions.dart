import 'package:keel_core/core/services/file_edit_collector.dart';
import 'package:keel_core/modules/agents/model/file_edit.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/file_editor_content.dart';

/// Lo que se puede hacer con un archivo cambiado desde la tarjeta de
/// cambios: preguntar sobre una línea, editarlo a mano y abrirlo en la
/// ventana del editor.
///
/// Cada superficie lo arma con su destino —el miembro de la sesión que lo
/// cambió, o el agente del chat 1:1— y la tarjeta compartida solo lo usa:
/// así el hilo de una sesión y el chat ofrecen las mismas acciones sin que
/// la tarjeta sepa a quién le habla.
///
/// Transitorio, no se serializa.
class FileChangeActions {
  const FileChangeActions({
    required this.workingDirectory,
    required this.onAskAboutLine,
    required this.onManualEditSaved,
    this.onOpenInWindow,
  });

  /// Contra qué se resuelve la ruta de un cambio que la CLI reportó
  /// relativa (`./src/algo.rs`): sin resolverla no se puede abrir.
  final String? workingDirectory;
  final AskAboutLineCallback onAskAboutLine;
  final ManualEditSavedCallback onManualEditSaved;

  /// Abre el archivo en su propia ventana. Null donde la ventana no tiene a
  /// quién devolverle la pregunta.
  final void Function(FileEdit edit)? onOpenInWindow;

  /// El cambio como lo abre el editor: con la ruta ya absoluta.
  FileEdit fileEditOf(ThreadFileChange change) => FileEdit(
    path: FileEditCollector.resolvePath(change.path, workingDirectory),
    beforeContent: change.before,
    afterContent: change.after,
  );

  /// Pregunta sobre una línea de [change] al destino de la superficie.
  Future<void> askAboutLine(
    ThreadFileChange change, {
    required int lineNumber,
    required String lineContent,
    required String question,
  }) => onAskAboutLine(
    filePath: fileEditOf(change).path,
    lineNumber: lineNumber,
    lineContent: lineContent,
    question: question,
  );

  /// Abre [change] en la ventana del editor, si la superficie puede.
  void openInWindow(ThreadFileChange change) =>
      onOpenInWindow?.call(fileEditOf(change));

  bool get canOpenInWindow => onOpenInWindow != null;

  FileChangeActions copyWith({
    String? workingDirectory,
    AskAboutLineCallback? onAskAboutLine,
    ManualEditSavedCallback? onManualEditSaved,
    void Function(FileEdit edit)? onOpenInWindow,
  }) => FileChangeActions(
    workingDirectory: workingDirectory ?? this.workingDirectory,
    onAskAboutLine: onAskAboutLine ?? this.onAskAboutLine,
    onManualEditSaved: onManualEditSaved ?? this.onManualEditSaved,
    onOpenInWindow: onOpenInWindow ?? this.onOpenInWindow,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileChangeActions &&
          workingDirectory == other.workingDirectory &&
          onAskAboutLine == other.onAskAboutLine &&
          onManualEditSaved == other.onManualEditSaved &&
          onOpenInWindow == other.onOpenInWindow;

  @override
  int get hashCode => Object.hash(
    workingDirectory,
    onAskAboutLine,
    onManualEditSaved,
    onOpenInWindow,
  );
}
