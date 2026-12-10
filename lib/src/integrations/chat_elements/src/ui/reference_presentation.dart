import 'dart:math' as math;

import 'package:path/path.dart' as p;

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/code_reference_context.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_content.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_target.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// Los tonos de una referencia abierta, derivados de [AppColors].
abstract final class ReferenceTones {
  static final linkUnderline = AppColors.brass.withValues(alpha: 0.5);
  static final openChip = AppColors.brass.withValues(alpha: 0.16);
  static final hitWash = AppColors.brass.withValues(alpha: 0.12);
  static final foldWash = AppColors.bg;
  static final actionEdge = ThreadTones.neutralEdge;
}

/// Las medidas del cuerpo de una referencia abierta.
abstract final class ReferencePeekMetrics {
  static const fontSize = 11.5;
  static const rowHeight = fontSize * 1.6;
  static const maxHeight = 220.0;

  /// El ancho de un carácter de la fuente monoespaciada, para medir la
  /// línea más larga sin dibujarla.
  static const charWidth = fontSize * 0.6;
  static const gutterPadding = 20.0;
  static const codePadding = 24.0;
}

extension ReferenceTargetPresentation on ReferenceTarget {
  /// «lib/src/modules/order/form/» y «form_context.dart», por separado: la
  /// carpeta en tono suave y el archivo en negrita.
  ({String folder, String file}) get pathParts => (
    folder: switch (p.dirname(relativePath)) {
      '.' => '',
      final folder => '$folder/',
    },
    file: p.basename(relativePath),
  );

  /// «línea 170», «líneas 170–175», o nada si no nombró una.
  String toLineLabel(AppLocalizations t) => switch ((line, lineEnd)) {
    (final int from, final int to) when to > from => t.referencePeekLines(
      from,
      to,
    ),
    (final int from, _) => t.referencePeekLine(from),
    (null, _) => '',
  };
}

extension ReferencePeekPresentation on ReferencePeek {
  /// El pie: «en el repo de #con-app · como está ahora · el cambio de esta
  /// sesión en esta línea: ninguno». Lo que no se sabe no se dice.
  String toFooter(AppLocalizations t) => [
    if (scope.repoLabel.isNotEmpty) t.referencePeekRepo(scope.repoLabel),
    t.referencePeekAsItIsNow,
    if (content?.lineChange case final change?)
      switch (scope.changeScope) {
        ReferenceChangeScope.session => t.referencePeekSessionChange(
          change.toLabel(t),
        ),
        ReferenceChangeScope.message => t.referencePeekMessageChange(
          change.toLabel(t),
        ),
      },
  ].join(' · ');

  /// Cuánto mide el código más ancho que se ve, para que el fondo de la
  /// línea resaltada llegue al borde aunque se desplace de costado.
  double contentWidth(double available) {
    final file = content;
    if (file == null) return available;
    final gutter =
        '${file.lines.length}'.length * ReferencePeekMetrics.charWidth +
        ReferencePeekMetrics.gutterPadding;
    final longest = file.lines.fold(
      0,
      (widest, line) => math.max(widest, line.length),
    );
    return math.max(
      available,
      gutter +
          longest * ReferencePeekMetrics.charWidth +
          ReferencePeekMetrics.codePadding,
    );
  }

  double get gutterWidth =>
      '${content?.lines.length ?? 0}'.length * ReferencePeekMetrics.charWidth +
      ReferencePeekMetrics.gutterPadding;

  double bodyHeight(int rowCount) => math.min(
    rowCount * ReferencePeekMetrics.rowHeight,
    ReferencePeekMetrics.maxHeight,
  );
}

extension ReferenceLineChangePresentation on ReferenceLineChange {
  String toLabel(AppLocalizations t) => switch (this) {
    ReferenceLineChange.none => t.referencePeekChangeNone,
    ReferenceLineChange.added => t.referencePeekChangeAdded,
    ReferenceLineChange.changed => t.referencePeekChangeChanged,
  };
}
