/// Los bloques cercados que un agente escribe como reporte o declaración —no
/// como código— y que el hilo dibuja como tarjeta en vez de como bloque de
/// código. El nombre de cada uno es la palabra que va después del ```.
enum ReportFenceKind {
  agent('agente'),
  counterfactuals('contrafactuales'),
  coverage('cobertura'),
  done('cumplido'),
  station('estacion'),
  verification('verificacion'),
  plan('plan'),
  project('proyecto'),
  rule('regla'),
  skill('skill'),
  workflow('workflow');

  const ReportFenceKind(this.fence);

  /// La palabra del fence de apertura.
  final String fence;

  /// El reporte que abre [fenceName], o null si es código común (dart, json…)
  /// y se queda como está.
  static ReportFenceKind? fromFence(String fenceName) {
    final normalized = fenceName.trim().toLowerCase();
    for (final kind in values) {
      if (kind.fence == normalized) return kind;
    }
    return null;
  }
}
