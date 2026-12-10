import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_context.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek.dart';

/// Las referencias abiertas en todos los chats, por mensaje, tramo de texto
/// y referencia. Vive fuera del widget porque el hilo es una lista
/// virtualizada: un mensaje que sale de la vista y vuelve tiene que volver
/// con la referencia abierta.
///
/// Estado de la vista: transitorio, no se serializa.
class ReferencePeekState {
  const ReferencePeekState({this.peeks = const {}});

  final Map<String, ReferencePeek> peeks;

  static String keyOf(CodeReferenceContext scope, String raw) =>
      '${scope.messageId}#${scope.partIndex}::$raw';

  bool isOpen(CodeReferenceContext scope, String raw) =>
      peeks.containsKey(keyOf(scope, raw));

  /// Las abiertas de un tramo de texto de un mensaje.
  List<ReferencePeek> openIn(CodeReferenceContext scope) => [
    for (final peek in peeks.values)
      if (peek.scope.messageId == scope.messageId &&
          peek.scope.partIndex == scope.partIndex)
        peek,
  ];

  ReferencePeekState withPeek(ReferencePeek peek) =>
      copyWith(peeks: {...peeks, peek.key: peek});

  ReferencePeekState without(String key) =>
      copyWith(peeks: {...peeks}..remove(key));

  ReferencePeekState copyWith({Map<String, ReferencePeek>? peeks}) =>
      ReferencePeekState(peeks: peeks ?? this.peeks);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferencePeekState &&
          peeks.length == other.peeks.length &&
          peeks.entries.every((entry) => other.peeks[entry.key] == entry.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    peeks.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}
