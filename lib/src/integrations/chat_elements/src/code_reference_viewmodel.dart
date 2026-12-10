import 'dart:async';
import 'dart:io';

import 'package:logger_rs/logger_rs.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/code_reference_resolver.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_resolution.dart';

/// Busca, en tandas y fuera del hilo de la UI, lo que nombran los `código`
/// de los mensajes: qué se encontró de cada uno, por carpeta de trabajo. Un
/// `código` que no nombra nada que exista queda como texto.
///
/// La lista de archivos de cada repo se guarda un rato para que cada tanda
/// nueva (un mensaje que llega) no lo recorra de nuevo.
class CodeReferenceViewModel extends ViewModel<CodeReferenceState> {
  CodeReferenceViewModel() : super(const CodeReferenceState());

  final _resolver = const CodeReferenceResolver();
  final _pending = <String, Map<String, CodeReference>>{};
  final _indexes = <String, ({DateTime at, List<String> files})>{};
  Timer? _batch;

  static const _batchDelay = Duration(milliseconds: 160);
  static const _indexLifetime = Duration(seconds: 30);

  @override
  void init() {}

  /// Donde se resuelve lo que nombra un chat suelto (1:1 o Keel AI): la
  /// misma carpeta en la que corre su CLI.
  String get looseWorkingDirectory =>
      Platform.environment['HOME'] ?? Directory.current.path;

  /// Lo que nombra [code], si parece una referencia, y lo encola para
  /// buscarlo en [workingDirectory] si todavía no se buscó. Se llama al
  /// montar el `código`: no avisa a nadie hasta tener la respuesta.
  CodeReference? track(String code, String workingDirectory) {
    final reference = CodeReference.tryParse(code);
    final directory = workingDirectory.trim();
    if (reference == null || directory.isEmpty) return null;
    if (data.hasLookedUp(directory, reference.raw)) return reference;
    updateSilently(
      data.withResolutions({
        CodeReferenceState.keyOf(directory, reference.raw):
            ReferenceResolution.pending,
      }),
    );
    _pending.putIfAbsent(directory, () => {})[reference.raw] = reference;
    _batch ??= Timer(_batchDelay, () => unawaited(_resolvePending()));
    return reference;
  }

  Future<void> _resolvePending() async {
    _batch = null;
    final batches = {..._pending};
    _pending.clear();
    for (final MapEntry(key: directory, value: references) in batches.entries) {
      final indexed = switch (_indexes[directory]) {
        (at: final at, files: final files)
            when DateTime.now().difference(at) < _indexLifetime =>
          files,
        _ => null,
      };
      try {
        final outcome = await _resolver.resolve(
          directory,
          references.values.toList(),
          indexedFiles: indexed,
        );
        if (outcome.files case final files? when indexed == null) {
          _indexes[directory] = (at: DateTime.now(), files: files);
        }
        transformState(
          (state) => state.withResolutions({
            for (final MapEntry(key: raw, value: resolution)
                in outcome.resolutions.entries)
              CodeReferenceState.keyOf(directory, raw): resolution,
          }),
        );
      } on Object catch (error) {
        // Lo que no se pudo buscar queda como texto, igual que lo que no
        // existe: el chat no se llena de avisos por una referencia.
        Log.w('code references in $directory not resolved: $error');
        transformState(
          (state) => state.withResolutions({
            for (final raw in references.keys)
              CodeReferenceState.keyOf(directory, raw):
                  ReferenceResolution.notFound,
          }),
        );
      }
    }
  }
}

mixin CodeReferenceService {
  static final ReactiveNotifier<CodeReferenceViewModel> instance =
      ReactiveNotifier<CodeReferenceViewModel>(CodeReferenceViewModel.new);
}
