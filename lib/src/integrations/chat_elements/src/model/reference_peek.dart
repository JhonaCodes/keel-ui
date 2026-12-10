import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_context.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_content.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_resolution.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_target.dart';

/// Una referencia abierta debajo de su párrafo: qué se nombró, dónde se
/// encontró, cuál de las coincidencias se eligió, lo que se leyó del
/// archivo y qué tramos plegados abrió el usuario.
///
/// Transitorio: vive en `ReferencePeekViewModel` mientras está abierta.
class ReferencePeek {
  const ReferencePeek({
    required this.key,
    required this.reference,
    required this.scope,
    required this.resolution,
    this.target,
    this.content,
    this.showBefore = false,
    this.showAfter = false,
  });

  /// Mensaje, tramo de texto y referencia: la misma referencia en otro
  /// párrafo se abre aparte.
  final String key;
  final CodeReference reference;
  final CodeReferenceContext scope;
  final ReferenceResolution resolution;

  /// Null mientras hay varias coincidencias y no se eligió ninguna.
  final ReferenceTarget? target;

  /// Null mientras se lee el archivo (o en una carpeta).
  final ReferencePeekContent? content;
  final bool showBefore;
  final bool showAfter;

  /// Varias coincidencias y ninguna elegida: se muestra la lista.
  bool get isPicking => target == null && !resolution.isFolder;

  bool get isLoading => target != null && content == null;

  /// Las filas del cuerpo: el tramo plegado de antes, las líneas a la vista
  /// y el tramo plegado de después.
  List<ReferencePeekRow> get rows {
    final file = content;
    if (file == null) return const [];
    final window = file.windowOf(showBefore: showBefore, showAfter: showAfter);
    final after = file.lines.length - window.to;
    return [
      if (window.from > 1)
        ReferencePeekFold(count: window.from - 1, isBefore: true),
      for (var number = window.from; number <= window.to; number++)
        ReferencePeekLine(
          number: number,
          text: file.lines[number - 1],
          isHit: file.isHit(number),
        ),
      if (after > 0) ReferencePeekFold(count: after, isBefore: false),
    ];
  }

  /// Hay algo plegado: «todo el archivo» tiene qué desplegar.
  bool get hasFolds => rows.any((row) => row is ReferencePeekFold);

  /// Lo que se ve, como texto: lo que copia «copiar». En una carpeta, sus
  /// elementos.
  String get copyText => switch (resolution.isFolder) {
    true => resolution.entries.map((entry) => entry.displayName).join('\n'),
    false => [
      for (final row in rows)
        if (row case ReferencePeekLine(:final text)) text,
    ].join('\n'),
  };

  ReferencePeek copyWith({
    String? key,
    CodeReference? reference,
    CodeReferenceContext? scope,
    ReferenceResolution? resolution,
    ReferenceTarget? target,
    ReferencePeekContent? content,
    bool? showBefore,
    bool? showAfter,
  }) => ReferencePeek(
    key: key ?? this.key,
    reference: reference ?? this.reference,
    scope: scope ?? this.scope,
    resolution: resolution ?? this.resolution,
    target: target ?? this.target,
    content: content ?? this.content,
    showBefore: showBefore ?? this.showBefore,
    showAfter: showAfter ?? this.showAfter,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferencePeek &&
          key == other.key &&
          reference == other.reference &&
          scope == other.scope &&
          resolution == other.resolution &&
          target == other.target &&
          content == other.content &&
          showBefore == other.showBefore &&
          showAfter == other.showAfter;

  @override
  int get hashCode => Object.hash(
    key,
    reference,
    scope,
    resolution,
    target,
    content,
    showBefore,
    showAfter,
  );
}
