import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/file_diff.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/file_change_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/file_editor_content.dart';

/// El editor de un archivo cambiado en el panel lateral: el mismo de la
/// ventana del editor (diff, edición con guardado y vista previa), sin salir
/// de la conversación. Guardar a mano le avisa al destino de [actions].
class FileEditPanel extends StatelessWidget {
  const FileEditPanel({super.key, required this.change, required this.actions});

  final ThreadFileChange change;
  final FileChangeActions actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: AppBar(
      backgroundColor: AppColors.bg,
      title: Text(
        change.fileName,
        maxLines: 1,
        overflow: .ellipsis,
        style: const TextStyle(fontSize: 14, fontWeight: .w600),
      ),
    ),
    body: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: FileEditorContent(
        fileEdit: actions.fileEditOf(change),
        onAskAboutLine: actions.onAskAboutLine,
        onManualEditSaved: actions.onManualEditSaved,
      ),
    ),
  );
}
