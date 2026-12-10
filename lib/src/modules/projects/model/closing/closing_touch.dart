import 'package:keel_core/shared/collection_equality.dart';

/// Cuánto tocó la sesión: archivos de producción y de test, líneas, y los
/// que se salieron del ticket según la auditoría.
///
/// Transitorio: lo arma `SessionClosingReader` y no se serializa.
class ClosingTouch {
  const ClosingTouch({
    this.productionFiles = 0,
    this.testFiles = 0,
    this.added = 0,
    this.removed = 0,
    this.outOfScope = const [],
  });

  final int productionFiles;
  final int testFiles;
  final int added;
  final int removed;
  final List<String> outOfScope;

  ClosingTouch copyWith({
    int? productionFiles,
    int? testFiles,
    int? added,
    int? removed,
    List<String>? outOfScope,
  }) => ClosingTouch(
    productionFiles: productionFiles ?? this.productionFiles,
    testFiles: testFiles ?? this.testFiles,
    added: added ?? this.added,
    removed: removed ?? this.removed,
    outOfScope: outOfScope ?? this.outOfScope,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClosingTouch &&
          productionFiles == other.productionFiles &&
          testFiles == other.testFiles &&
          added == other.added &&
          removed == other.removed &&
          CollectionEquality.list(outOfScope, other.outOfScope);

  @override
  int get hashCode => Object.hash(
    productionFiles,
    testFiles,
    added,
    removed,
    Object.hashAll(outOfScope),
  );
}
