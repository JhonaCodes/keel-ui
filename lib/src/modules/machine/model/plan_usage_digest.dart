import 'package:keel_core/shared/collection_equality.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_line.dart';

/// Lo que muestra el bloque «Uso de planes»: una cuenta desplegada —la que
/// está en uso— y las demás plegadas en una línea cada una.
///
/// Estado transitorio de dibujo, sin `toJson` / `fromJson`.
class PlanUsageDigest {
  const PlanUsageDigest({
    this.isReading = false,
    this.featured,
    this.folded = const [],
  });

  /// Todavía no hubo una primera lectura.
  final bool isReading;

  /// La cuenta desplegada; null cuando no hay ninguna con números.
  final PlanUsageLine? featured;

  /// El resto, en el orden de los proveedores.
  final List<PlanUsageLine> folded;

  /// Ya se leyó y ninguna cuenta tiene números.
  bool get isEmpty => !isReading && featured == null && folded.isEmpty;

  PlanUsageDigest copyWith({
    bool? isReading,
    PlanUsageLine? featured,
    List<PlanUsageLine>? folded,
  }) => PlanUsageDigest(
    isReading: isReading ?? this.isReading,
    featured: featured ?? this.featured,
    folded: folded ?? this.folded,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanUsageDigest &&
          isReading == other.isReading &&
          featured == other.featured &&
          CollectionEquality.list(folded, other.folded);

  @override
  int get hashCode => Object.hash(isReading, featured, Object.hashAll(folded));
}
