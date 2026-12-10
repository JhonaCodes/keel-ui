import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_resolution.dart';

/// Lo que ya se buscó de cada referencia, por carpeta de trabajo: así un
/// `código` que se repite en veinte mensajes se busca una sola vez.
///
/// Estado de la vista: transitorio, no se serializa.
class CodeReferenceState {
  const CodeReferenceState({this.resolutions = const {}});

  final Map<String, ReferenceResolution> resolutions;

  static String keyOf(String workingDirectory, String raw) =>
      '$workingDirectory::$raw';

  ReferenceResolution resolutionOf(String workingDirectory, String raw) =>
      resolutions[keyOf(workingDirectory, raw)] ?? ReferenceResolution.pending;

  bool hasLookedUp(String workingDirectory, String raw) =>
      resolutions.containsKey(keyOf(workingDirectory, raw));

  CodeReferenceState withResolutions(Map<String, ReferenceResolution> found) =>
      copyWith(resolutions: {...resolutions, ...found});

  CodeReferenceState copyWith({
    Map<String, ReferenceResolution>? resolutions,
  }) => CodeReferenceState(resolutions: resolutions ?? this.resolutions);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CodeReferenceState &&
          resolutions.length == other.resolutions.length &&
          resolutions.entries.every(
            (entry) => other.resolutions[entry.key] == entry.value,
          );

  @override
  int get hashCode => Object.hashAllUnordered(
    resolutions.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}
