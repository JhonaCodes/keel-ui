import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/code_reference_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_context.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/reference_peek_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/code_reference_scope.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/dashed_underline_painter.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/reference_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un `código` del texto de un agente. Si nombra un archivo, una carpeta o
/// un símbolo que existe en la carpeta de trabajo, se puede abrir: subrayado
/// punteado en latón, y un clic abre (o cierra) la referencia debajo de su
/// párrafo. Si no nombra nada que exista, es [child] tal cual: texto, sin
/// avisos.
///
/// Se busca al montarse, en tanda con los demás del hilo; hasta tener la
/// respuesta se ve como texto.
class ReferenceCode extends StatefulWidget {
  const ReferenceCode({
    super.key,
    required this.code,
    required this.fontSize,
    required this.child,
  });

  final String code;
  final double fontSize;

  /// Cómo se ve el `código` cuando no lleva a ningún lado.
  final Widget child;

  @override
  State<ReferenceCode> createState() => _ReferenceCodeState();
}

class _ReferenceCodeState extends State<ReferenceCode> {
  CodeReferenceContext? _scope;
  CodeReference? _reference;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = CodeReferenceScope.maybeOf(context);
    _track();
  }

  @override
  void didUpdateWidget(ReferenceCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code) _track();
  }

  void _track() => _reference = switch (_scope) {
    final scope? => CodeReferenceService.instance.notifier.track(
      widget.code,
      scope.workingDirectory,
    ),
    null => null,
  };

  @override
  Widget build(BuildContext context) => switch ((_scope, _reference)) {
    (final scope?, final reference?) => _TrackedReference(
      scope: scope,
      reference: reference,
      fontSize: widget.fontSize,
      child: widget.child,
    ),
    _ => widget.child,
  };
}

/// Espera la búsqueda: se puede abrir si se encontró.
class _TrackedReference extends StatelessWidget {
  const _TrackedReference({
    required this.scope,
    required this.reference,
    required this.fontSize,
    required this.child,
  });

  final CodeReferenceContext scope;
  final CodeReference reference;
  final double fontSize;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<CodeReferenceViewModel, CodeReferenceState>(
        viewmodel: CodeReferenceService.instance.notifier,
        build: (state, viewmodel, keep) => switch (state
            .resolutionOf(scope.workingDirectory, reference.raw)
            .isFound) {
          true => _OpenableReference(
            scope: scope,
            reference: reference,
            fontSize: fontSize,
          ),
          false => child,
        },
      );
}

class _OpenableReference extends StatelessWidget {
  const _OpenableReference({
    required this.scope,
    required this.reference,
    required this.fontSize,
  });

  final CodeReferenceContext scope;
  final CodeReference reference;
  final double fontSize;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<ReferencePeekViewModel, ReferencePeekState>(
        viewmodel: ReferencePeekService.instance.notifier,
        build: (state, viewmodel, keep) => _ReferenceLink(
          code: reference.raw,
          fontSize: fontSize,
          isOpen: state.isOpen(scope, reference.raw),
          onTap: () => viewmodel.toggle(scope, reference),
        ),
      );
}

/// El `código` que se abre: fondo realzado (más cálido si está abierto) y
/// subrayado punteado.
class _ReferenceLink extends StatelessWidget {
  const _ReferenceLink({
    required this.code,
    required this.fontSize,
    required this.isOpen,
    required this.onTap,
  });

  final String code;
  final double fontSize;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 1),
    child: Material(
      color: isOpen ? ReferenceTones.openChip : AppColors.raise,
      shape: AppRadius.control.smoothBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: AppRadius.control.smoothBorder(),
        hoverColor: ReferenceTones.openChip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          child: CustomPaint(
            foregroundPainter: DashedUnderlinePainter(
              color: ReferenceTones.linkUnderline,
            ),
            child: Text(
              code,
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: fontSize * 0.9,
                height: 1.3,
                color: AppColors.brass,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
