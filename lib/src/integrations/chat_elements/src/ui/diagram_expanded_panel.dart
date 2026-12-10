import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/diagram_fit.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/flowchart_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un diagrama entero, en el panel lateral: llena el ancho, se recorre a lo
/// alto arrastrando o deslizando, y se acerca o se aleja con el pellizco o
/// la rueda.
class DiagramExpandedPanel extends StatelessWidget {
  const DiagramExpandedPanel({
    super.key,
    required this.title,
    required this.natural,
    required this.child,
  });

  final String title;

  /// El tamaño al que [child] se dibuja sin escalar.
  final Size natural;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      _PanelHeader(title: title),
      const Divider(height: 1),
      Expanded(
        child: _ZoomableDiagram(natural: natural, child: child),
      ),
      const _PanelHint(),
    ],
  );
}

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 10, 10),
    child: Row(
      spacing: 10,
      children: [
        const Icon(Icons.account_tree_outlined, size: 15, color: AppColors.ink),
        Expanded(
          child: Text(
            title.toDiagramTitle(AppLocalizations.of(context)),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: .w600,
              color: AppColors.ink,
            ),
          ),
        ),
        IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          iconSize: 16,
          style: IconButton.styleFrom(shape: AppRadius.control.smoothBorder()),
          color: AppColors.inkSoft,
          icon: const Icon(Icons.close),
          onPressed: Navigator.of(context).pop,
        ),
      ],
    ),
  );
}

/// El lienzo con zoom: el diagrama arranca a lo ancho del panel y se mueve
/// libre, también más allá del borde cuando está acercado.
class _ZoomableDiagram extends StatelessWidget {
  const _ZoomableDiagram({required this.natural, required this.child});

  final Size natural;
  final Widget child;

  static const _padding = 24.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final fit = DiagramFit.inPanel(
        natural,
        constraints.maxWidth - _padding * 2,
      );
      return InteractiveViewer(
        constrained: false,
        minScale: DiagramFit.minPanelScale,
        maxScale: 4,
        boundaryMargin: const EdgeInsets.all(160),
        child: SizedBox(
          width: fit.canvasWidth(constraints.maxWidth, _padding),
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: Align(
              alignment: .topCenter,
              child: SizedBox.fromSize(
                size: fit.size,
                child: FittedBox(
                  child: SizedBox.fromSize(
                    size: natural,
                    child: ColoredBox(
                      color: FlowchartTones.canvas,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _PanelHint extends StatelessWidget {
  const _PanelHint();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: Text(
      AppLocalizations.of(context).diagramPanelHint,
      maxLines: 1,
      overflow: .ellipsis,
      style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
    ),
  );
}
