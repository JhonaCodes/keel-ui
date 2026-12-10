import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/image_export.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/diagram_fit.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/diagram_expanded_panel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un diagrama en el hilo, en la misma tarjeta que los reportes: el título
/// arriba con sus acciones —ampliar, guardar PNG, copiar el código— y el
/// diagrama debajo, siempre entero a lo ancho.
///
/// [child] se dibuja a [natural] y la tarjeta lo escala (ver
/// [DiagramFit]): nunca hay que desplazarse de costado, y si queda muy alto
/// se corta con un velo y se abre completo en el panel ampliado, con zoom.
/// El PNG sale de [pngBytes] si ya es una imagen, o de lo que se dibuja.
class DiagramCard extends StatefulWidget {
  const DiagramCard({
    super.key,
    required this.title,
    required this.natural,
    required this.child,
    this.source = '',
    this.pngBytes,
  });

  final String title;

  /// El tamaño al que [child] se dibuja sin escalar.
  final Size natural;
  final Widget child;

  /// El código mermaid, para copiarlo; vacío si no hay qué copiar.
  final String source;
  final Uint8List? pngBytes;

  static const _panelWidth = 1120.0;

  @override
  State<DiagramCard> createState() => _DiagramCardState();
}

class _DiagramCardState extends State<DiagramCard> {
  final _boundaryKey = GlobalKey();

  Future<void> _savePng() async {
    final fileName = AppLocalizations.of(context).diagramFileName;
    final bytes = widget.pngBytes ?? await _boundaryKey.toPngBytes();
    if (bytes == null) return;
    await savePngBytes(bytes, suggestedName: fileName);
  }

  void _expand() => unawaited(
    showFormPanel<void>(
      context,
      width: DiagramCard._panelWidth,
      child: DiagramExpandedPanel(
        title: widget.title,
        natural: widget.natural,
        child: widget.child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: .antiAlias,
    decoration: ShapeDecoration(
      color: AppColors.panel,
      shape: ThreadReportCard.radius.smoothBorder(
        side: const BorderSide(color: AppColors.rule),
      ),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _DiagramHeader(
          title: widget.title,
          source: widget.source,
          onExpand: _expand,
          onSave: () => unawaited(_savePng()),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: _FittedDiagram(
            natural: widget.natural,
            onExpand: _expand,
            child: RepaintBoundary(
              key: _boundaryKey,
              child: ColoredBox(
                color: FlowchartTones.canvas,
                child: widget.child,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// La cabeza de la tarjeta, como la de los reportes: ícono, título en
/// negrita que se corta si no entra, y las acciones a la derecha.
class _DiagramHeader extends StatelessWidget {
  const _DiagramHeader({
    required this.title,
    required this.source,
    required this.onExpand,
    required this.onSave,
  });

  final String title;
  final String source;
  final VoidCallback onExpand;
  final VoidCallback onSave;

  /// Por debajo de este ancho las acciones quedan solo con su ícono, para
  /// que el título se lea.
  static const _compactBelow = 560.0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => _HeaderRow(
          title: title.toDiagramTitle(t),
          source: source,
          onExpand: onExpand,
          onSave: onSave,
          isCompact: constraints.maxWidth < _compactBelow,
        ),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.title,
    required this.source,
    required this.onExpand,
    required this.onSave,
    required this.isCompact,
  });

  final String title;
  final String source;
  final VoidCallback onExpand;
  final VoidCallback onSave;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      spacing: 10,
      children: [
        const Icon(Icons.account_tree_outlined, size: 13, color: AppColors.ink),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: .w600,
              color: AppColors.ink,
            ),
          ),
        ),
        Row(
          spacing: 6,
          children: [
            _DiagramAction(
              label: t.diagramExpand,
              icon: Icons.open_in_full,
              tooltip: t.diagramExpandTooltip,
              isCompact: isCompact,
              onTap: onExpand,
            ),
            _DiagramAction(
              label: t.diagramSavePng,
              icon: Icons.download_outlined,
              tooltip: t.actionSaveAsPng,
              isCompact: isCompact,
              onTap: onSave,
            ),
            if (source.isNotEmpty)
              _CopySourceAction(source: source, isCompact: isCompact),
          ],
        ),
      ],
    );
  }
}

/// Una acción de diagrama: chica, con borde, en una línea. Compacta, solo
/// el ícono (el texto queda en la ayuda).
class _DiagramAction extends StatelessWidget {
  const _DiagramAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.tooltip = '',
    this.isCompact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool isCompact;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: AppColors.panel,
      shape: AppRadius.control.smoothBorder(
        side: BorderSide(color: ThreadTones.neutralEdge),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: AppRadius.control.smoothBorder(),
        hoverColor: AppColors.raise,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 6 : 8,
            vertical: isCompact ? 4 : 3,
          ),
          child: isCompact
              ? Icon(icon, size: 13, color: AppColors.inkSoft)
              : Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkSoft,
                  ),
                ),
        ),
      ),
    ),
  );
}

/// «⧉ copiar» el código mermaid, que pasa a «✓ copiado» un momento.
class _CopySourceAction extends StatefulWidget {
  const _CopySourceAction({required this.source, required this.isCompact});

  final String source;
  final bool isCompact;

  @override
  State<_CopySourceAction> createState() => _CopySourceActionState();
}

class _CopySourceActionState extends State<_CopySourceAction> {
  bool _isCopied = false;
  Timer? _reset;

  static const _checkFor = Duration(milliseconds: 1500);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.source));
    if (!mounted) return;
    setState(() => _isCopied = true);
    _reset?.cancel();
    _reset = Timer(_checkFor, () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _DiagramAction(
      label: _isCopied ? t.diagramCopied : t.diagramCopy,
      icon: _isCopied ? Icons.check : Icons.copy_rounded,
      tooltip: t.diagramCopyTooltip,
      isCompact: widget.isCompact,
      onTap: () => unawaited(_copy()),
    );
  }
}

/// El diagrama escalado al ancho que hay, centrado. Si pasa del alto
/// máximo, se corta con un velo y «ver completo».
class _FittedDiagram extends StatelessWidget {
  const _FittedDiagram({
    required this.natural,
    required this.onExpand,
    required this.child,
  });

  final Size natural;
  final VoidCallback onExpand;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final fit = DiagramFit.inCard(natural, constraints.maxWidth);
      return Center(
        child: SizedBox(
          width: fit.size.width,
          height: fit.visibleHeight,
          child: Stack(
            children: [
              Positioned.fill(
                child: FittedBox(
                  fit: .fitWidth,
                  alignment: .topCenter,
                  clipBehavior: .hardEdge,
                  child: SizedBox.fromSize(size: natural, child: child),
                ),
              ),
              if (fit.isClipped) _ClippedFade(onExpand: onExpand),
            ],
          ),
        ),
      );
    },
  );
}

/// El final de un diagrama cortado: se desvanece en el fondo de la tarjeta,
/// con la acción para verlo entero.
class _ClippedFade extends StatelessWidget {
  const _ClippedFade({required this.onExpand});

  final VoidCallback onExpand;

  static const _height = 72.0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: _height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: .topCenter,
            end: .bottomCenter,
            colors: [FlowchartTones.fadeStart, FlowchartTones.fadeEnd],
          ),
        ),
        child: Align(
          alignment: .bottomCenter,
          child: _DiagramAction(
            label: t.diagramShowAll,
            icon: Icons.open_in_full,
            tooltip: t.diagramExpandTooltip,
            onTap: onExpand,
          ),
        ),
      ),
    );
  }
}
