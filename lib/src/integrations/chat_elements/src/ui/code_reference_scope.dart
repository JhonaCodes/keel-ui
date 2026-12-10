import 'package:flutter/widgets.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_context.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';

/// Contra qué se resuelven las referencias del texto que está abajo: la
/// carpeta de trabajo, el nombre del repo, los cambios y, adentro de un
/// mensaje, su id y su tramo. Sin uno arriba, el texto no tiene referencias
/// clicables.
///
/// El hilo lo pone una vez para todos sus mensajes; cada tramo de texto de
/// un mensaje le suma lo suyo con [CodeReferencePart]. Un [context] null
/// corta las referencias para lo de abajo (las tarjetas de un reporte).
class CodeReferenceScope extends InheritedWidget {
  const CodeReferenceScope({
    super.key,
    required this.context,
    required super.child,
  });

  final CodeReferenceContext? context;

  static CodeReferenceContext? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CodeReferenceScope>()?.context;

  @override
  bool updateShouldNotify(CodeReferenceScope oldWidget) =>
      context != oldWidget.context;
}

/// Un tramo de texto de un mensaje: le suma al alcance del hilo el id del
/// mensaje, cuál tramo es y, en un chat, los cambios de ese mensaje.
class CodeReferencePart extends StatelessWidget {
  const CodeReferencePart({
    super.key,
    required this.messageId,
    required this.partIndex,
    required this.child,
    this.changes,
  });

  final String messageId;
  final int partIndex;
  final Widget child;

  /// Los cambios de este mensaje; null usa los del hilo.
  final List<ThreadFileChange>? changes;

  @override
  Widget build(BuildContext context) =>
      switch (CodeReferenceScope.maybeOf(context)) {
        final thread? => CodeReferenceScope(
          context: thread.copyWith(
            messageId: messageId,
            partIndex: partIndex,
            changes: changes,
          ),
          child: child,
        ),
        null => child,
      };
}
