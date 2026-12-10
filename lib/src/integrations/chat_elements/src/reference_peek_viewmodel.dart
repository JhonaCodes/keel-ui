import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/code_reference_resolver.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/code_reference_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_context.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/markdown_segment.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_target.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';

/// Las referencias abiertas debajo de sus párrafos, en todos los chats:
/// abrir y cerrar, elegir entre varias coincidencias, desplegar lo plegado,
/// y leer el archivo (fuera del hilo de la UI) con lo que la sesión le hizo
/// a la línea.
class ReferencePeekViewModel extends ViewModel<ReferencePeekState> {
  ReferencePeekViewModel() : super(const ReferencePeekState());

  final _resolver = const CodeReferenceResolver();

  @override
  void init() {}

  /// Abre [reference] debajo de su párrafo, o la cierra si ya estaba
  /// abierta. Una referencia que no se encontró no se abre.
  void toggle(CodeReferenceContext scope, CodeReference reference) {
    final key = ReferencePeekState.keyOf(scope, reference.raw);
    if (data.peeks.containsKey(key)) {
      close(key);
      return;
    }
    final resolution = CodeReferenceService.instance.notifier.data.resolutionOf(
      scope.workingDirectory,
      reference.raw,
    );
    if (!resolution.isFound) return;
    final target = switch (resolution.targets) {
      [final only] => only,
      _ => null,
    };
    transformState(
      (state) => state.withPeek(
        ReferencePeek(
          key: key,
          reference: reference,
          scope: scope,
          resolution: resolution,
          target: target,
        ),
      ),
    );
    if (target != null) unawaited(_load(key, target));
  }

  /// Elige una de las varias coincidencias y la abre.
  void choose(String key, ReferenceTarget target) {
    final peek = data.peeks[key];
    if (peek == null) return;
    transformState((state) => state.withPeek(peek.copyWith(target: target)));
    unawaited(_load(key, target));
  }

  void showBefore(String key) => _update(key, showBefore: true);

  void showAfter(String key) => _update(key, showAfter: true);

  /// «todo el archivo»: despliega lo plegado de los dos lados.
  void showWholeFile(String key) =>
      _update(key, showBefore: true, showAfter: true);

  void close(String key) => transformState((state) => state.without(key));

  void _update(String key, {bool? showBefore, bool? showAfter}) {
    final peek = data.peeks[key];
    if (peek == null) return;
    transformState(
      (state) => state.withPeek(
        peek.copyWith(showBefore: showBefore, showAfter: showAfter),
      ),
    );
  }

  /// [markdown] partido para dibujar las referencias abiertas de [scope]
  /// justo debajo del párrafo que las nombra. Sin ninguna abierta, un solo
  /// tramo: el texto se dibuja igual que siempre.
  List<MarkdownSegment> segmentsOf(
    String markdown,
    CodeReferenceContext scope,
  ) {
    final pending = data.openIn(scope);
    if (pending.isEmpty) return [MarkdownSegment(text: markdown)];
    final segments = <MarkdownSegment>[];
    final paragraphs = <String>[];
    for (final block in markdown.toMarkdownBlocks()) {
      paragraphs.add(block);
      final here = [
        for (final peek in pending)
          if (block.contains('`${peek.reference.raw}`')) peek,
      ];
      if (here.isEmpty) continue;
      pending.removeWhere(here.contains);
      segments.add(MarkdownSegment(text: paragraphs.join('\n\n'), peeks: here));
      paragraphs.clear();
    }
    if (paragraphs.isNotEmpty || pending.isNotEmpty) {
      segments.add(
        MarkdownSegment(text: paragraphs.join('\n\n'), peeks: pending),
      );
    }
    return segments;
  }

  Future<void> _load(String key, ReferenceTarget target) async {
    final scope = data.peeks[key]?.scope;
    if (scope == null) return;
    final change = _changeOf(scope, target.path);
    final content = await _resolver.load(
      path: target.path,
      line: target.line,
      lineEnd: target.lineEnd,
      hasChange: change != null,
      before: change?.before,
    );
    final current = data.peeks[key];
    if (current == null || current.target != target) return;
    // Lo que no se pudo leer (binario, borrado, sin permiso) se cierra sin
    // aviso: es una referencia, no un error del chat.
    transformState(
      (state) => switch (content) {
        final read? => state.withPeek(current.copyWith(content: read)),
        null => state.without(key),
      },
    );
  }

  /// El cambio de la sesión (o del mensaje) sobre el archivo en [path], si
  /// lo tocó.
  ThreadFileChange? _changeOf(CodeReferenceContext scope, String path) {
    final wanted = p.normalize(path);
    return scope.changes
        .where(
          (change) =>
              p.normalize(
                p.isAbsolute(change.path)
                    ? change.path
                    : p.join(scope.workingDirectory, change.path),
              ) ==
              wanted,
        )
        .firstOrNull;
  }
}

mixin ReferencePeekService {
  static final ReactiveNotifier<ReferencePeekViewModel> instance =
      ReactiveNotifier<ReferencePeekViewModel>(ReferencePeekViewModel.new);
}
