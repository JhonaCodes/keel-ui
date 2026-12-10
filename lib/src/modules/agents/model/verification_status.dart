/// Cómo quedó un chequeo de un ```verificacion: [ok] pasó, [failed] falló,
/// [pending] se intentó y quedó sin resolver, [notDone] no se hizo (y el
/// resultado dice por qué).
enum VerificationStatus {
  ok,
  failed,
  pending,
  notDone;

  /// El `estado:` que escribió el agente. Lo que no se reconoce queda
  /// [pending]: un estado ilegible no se puede mostrar como verificado.
  static VerificationStatus fromLabel(String label) =>
      switch (label.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_')) {
        'ok' || 'pasa' || 'paso' || 'pass' || 'passed' || '✓' || 'listo' => ok,
        'falla' || 'fallo' || 'fail' || 'failed' || 'error' || '✗' => failed,
        'sin_hacer' ||
        'no_hecho' ||
        'skip' ||
        'skipped' ||
        'omitido' ||
        'not_done' ||
        '–' ||
        '-' => notDone,
        _ => pending,
      };
}
