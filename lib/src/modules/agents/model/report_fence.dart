import 'package:keel_core/modules/projects/model/migration_coverage.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence_kind.dart';

/// Un campo `clave: valor` de un bloque de reporte. Una línea que no abre
/// campo se suma al anterior, así que [value] puede tener varias líneas.
typedef ReportFenceField = ({String key, String value});

/// Un bloque de reporte o declaración (```agente, ```plan, ```regla…) leído
/// como campos, para dibujarlo como tarjeta con su grilla de etiqueta y
/// valor en vez de líneas crudas detrás de «Ver».
///
/// [identity] es el `nombre` o el `handle` del bloque: va en el encabezado
/// de la tarjeta, no como un campo más. Transitorio: se lee del texto del
/// mensaje en cada dibujo y no se guarda.
class ReportFence {
  const ReportFence({
    required this.kind,
    required this.fields,
    this.identity = '',
  });

  /// Lee [source] con la misma forma que el parser de declaraciones de
  /// keel-core: `clave:` al principio de la línea abre un campo.
  factory ReportFence.parse(ReportFenceKind kind, String source) {
    final fields = <ReportFenceField>[];
    for (final rawLine in source.split('\n')) {
      final match = _fieldPattern.firstMatch(rawLine.trimLeft());
      final key = match?.group(1);
      if (key != null) {
        fields.add((
          key: key.toLowerCase(),
          value: (match?.group(2) ?? '').trimRight(),
        ));
        continue;
      }
      if (fields.isEmpty || rawLine.trim().isEmpty) continue;
      final previous = fields.removeLast();
      fields.add((
        key: previous.key,
        value: '${previous.value}\n${rawLine.trimRight()}'.trim(),
      ));
    }

    final identityField = fields
        .where((field) => _identityKeys.contains(field.key))
        .firstOrNull;
    return ReportFence(
      kind: kind,
      identity: identityField?.value ?? '',
      fields: [
        for (final field in fields)
          if (field != identityField) field,
      ],
    );
  }

  static final _fieldPattern = RegExp(r'^([a-zA-Z_áéíóúñÁÉÍÓÚÑ]+):\s*(.*)$');
  static const _identityKeys = {'nombre', 'handle'};

  final ReportFenceKind kind;
  final String identity;
  final List<ReportFenceField> fields;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReportFence &&
          kind == other.kind &&
          identity == other.identity &&
          fields.length == other.fields.length &&
          Iterable.generate(
            fields.length,
          ).every((index) => fields[index] == other.fields[index]);

  @override
  int get hashCode => Object.hash(kind, identity, Object.hashAll(fields));
}

/// Cómo se leen los valores de un campo: las listas separadas por coma van
/// en una sola línea con «·», las capacidades (`;;`) una por línea, y el
/// `|` del puesto de un punto del plan se lee como «·».
extension ReportFenceFieldLines on ReportFenceField {
  static const _commaLists = {
    'agentes',
    'conocimiento',
    'gates',
    'hooks',
    'mcps',
    'reglas',
    'saber',
    'skills',
    'tools',
    'workflows',
  };
  static const _capabilities = 'capacidades';

  List<String> get lines {
    if (key == _capabilities) return _split(value, ';;', joiner: null);
    if (_commaLists.contains(key)) return _split(value, ',', joiner: ' · ');
    return _split(value, '\n', joiner: null);
  }

  static List<String> _split(
    String value,
    String separator, {
    required String? joiner,
  }) {
    final parts = value
        .split(separator)
        .map((part) => part.replaceAll('|', '·').trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (joiner == null || parts.isEmpty) return parts;
    return [parts.join(joiner)];
  }
}

/// Los bloques ```cobertura: un área por bloque (`area`, `estado`, `motivo`),
/// como los registra el store. Un mensaje que cierra varias áreas escribe
/// varios bloques seguidos, y el hilo los junta en una sola matriz.
extension CoverageFenceText on String {
  static final _coverageFence = RegExp(
    r'```cobertura[^\S\n]*\n([\s\S]*?)```',
    caseSensitive: false,
  );
  static const _areaKey = 'area';
  static const _statusKeys = {'estado', 'status'};
  static const _rationaleKeys = {'motivo', 'rationale'};

  /// El texto con todos los ```cobertura del mensaje juntos en el primero:
  /// ocho bloques de un área cada uno se leen como UNA matriz, no como ocho
  /// tarjetas repetidas.
  String withMergedCoverageFences() {
    final fences = _coverageFence.allMatches(this).toList();
    if (fences.length < 2) return this;
    final merged = fences
        .map((fence) => (fence.group(1) ?? '').trim())
        .where((body) => body.isNotEmpty)
        .join('\n\n');
    final buffer = StringBuffer();
    var cursor = 0;
    for (final (index, fence) in fences.indexed) {
      buffer.write(substring(cursor, fence.start));
      if (index == 0) buffer.write('```cobertura\n$merged\n```');
      cursor = fence.end;
    }
    buffer.write(substring(cursor));
    return buffer.toString();
  }

  /// El cuerpo de un ```cobertura como áreas, en el orden de la matriz. Un
  /// área repetida se queda con su última declaración, igual que el store;
  /// un área que no existe se ignora.
  List<MigrationCoverageItem> toCoverageItems() {
    final byArea = <MigrationCoverageArea, MigrationCoverageItem>{};
    MigrationCoverageItem? current;
    var inRationale = false;

    void close() {
      if (current case final MigrationCoverageItem item) {
        byArea[item.area] = item.copyWith(rationale: item.rationale.trim());
      }
    }

    for (final rawLine in split('\n')) {
      final separator = rawLine.indexOf(':');
      final key = separator < 0
          ? ''
          : rawLine.substring(0, separator).trim().toLowerCase();
      final value = separator < 0
          ? ''
          : rawLine.substring(separator + 1).trim();

      switch (key) {
        case _areaKey:
          close();
          current = switch (_areaOf(value)) {
            final MigrationCoverageArea area => MigrationCoverageItem(
              area: area,
            ),
            null => null,
          };
          inRationale = false;
        case _ when _statusKeys.contains(key):
          current = current?.copyWith(status: _statusOf(value));
          inRationale = false;
        case _ when _rationaleKeys.contains(key):
          current = current?.copyWith(rationale: value);
          inRationale = true;
        case _ when inRationale && rawLine.trim().isNotEmpty:
          current = current?.copyWith(
            rationale: '${current.rationale}\n${rawLine.trim()}',
          );
      }
    }
    close();

    return [for (final area in MigrationCoverageArea.values) ?byArea[area]];
  }

  static MigrationCoverageArea? _areaOf(String name) {
    final normalized = name.toLowerCase();
    for (final area in MigrationCoverageArea.values) {
      if (area.name.toLowerCase() == normalized) return area;
    }
    return null;
  }

  static MigrationCoverageStatus _statusOf(String name) =>
      switch (name.toLowerCase()) {
        'satisfied' || 'satisfecho' => MigrationCoverageStatus.satisfied,
        'notapplicable' ||
        'not_applicable' ||
        'no_aplica' => MigrationCoverageStatus.notApplicable,
        _ => MigrationCoverageStatus.pending,
      };
}
