import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek.dart';

/// Un tramo de un texto en markdown y las referencias abiertas que van justo
/// debajo de su último párrafo. Un texto sin referencias abiertas es un solo
/// tramo sin ninguna.
///
/// Transitorio: lo arma `ReferencePeekViewModel.segmentsOf` en cada dibujo.
class MarkdownSegment {
  const MarkdownSegment({required this.text, this.peeks = const []});

  final String text;
  final List<ReferencePeek> peeks;

  MarkdownSegment copyWith({String? text, List<ReferencePeek>? peeks}) =>
      MarkdownSegment(text: text ?? this.text, peeks: peeks ?? this.peeks);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarkdownSegment &&
          text == other.text &&
          CollectionEquality.list(peeks, other.peeks);

  @override
  int get hashCode => Object.hash(text, Object.hashAll(peeks));
}

/// Un texto en markdown partido en sus bloques (párrafos, listas, bloques
/// cercados), por las líneas en blanco que quedan fuera de un bloque
/// cercado: un bloque de código con líneas en blanco adentro sigue entero.
extension MarkdownBlocks on String {
  static final _fence = RegExp(r'^\s*(```|~~~)');

  List<String> toMarkdownBlocks() {
    final blocks = <String>[];
    final current = <String>[];
    var inFence = false;
    for (final line in split('\n')) {
      if (_fence.hasMatch(line)) inFence = !inFence;
      if (!inFence && line.trim().isEmpty) {
        if (current.isNotEmpty) blocks.add(current.join('\n'));
        current.clear();
        continue;
      }
      current.add(line);
    }
    if (current.isNotEmpty) blocks.add(current.join('\n'));
    return blocks;
  }
}
