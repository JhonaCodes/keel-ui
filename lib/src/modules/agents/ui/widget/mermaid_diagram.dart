import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/image_export.dart';
import 'package:keel_ui/src/modules/agents/model/mermaid_render.dart';
import 'package:keel_ui/src/modules/agents/service/mermaid_render_cache.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/diagram_save_badge.dart';

/// Un bloque ```mermaid dibujado.
///
/// El alto es estable a propósito, porque el diagrama vive dentro de un hilo
/// que se desplaza: mientras se dibuja ocupa un alto fijo, y apenas llega ya
/// sabe su tamaño ([MermaidRender]) y lo reserva antes de pintar el PNG, en
/// vez de pasar por un frame de alto cero mientras la imagen se decodifica.
/// Un diagrama que ya se dibujó en esta corrida sale del caché
/// ([MermaidRenderService]) en el primer frame, a su alto final: volver a
/// pasar por un mensaje no mueve el scroll.
class MermaidDiagram extends StatefulWidget {
  const MermaidDiagram({super.key, required this.code});

  final String code;

  @override
  State<MermaidDiagram> createState() => _MermaidDiagramState();
}

class _MermaidDiagramState extends State<MermaidDiagram> {
  MermaidRenderKey? _key;
  Future<MermaidRender>? _future;
  MermaidRender? _ready;

  MermaidRenderCache get _cache => MermaidRenderService.cache.notifier;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(MermaidDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code) _resolve();
  }

  void _resolve() {
    final theme = Theme.of(context);
    final key = (
      code: widget.code,
      dark: theme.brightness == Brightness.dark,
      backgroundHex: theme.colorScheme.surfaceContainerHigh.toRgbHex(),
    );
    if (key == _key) return;
    _key = key;
    _ready = _cache.readyFor(key);
    _future = _cache.render(key);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<MermaidRender>(
    future: _future,
    initialData: _ready,
    builder: (context, snapshot) => switch (snapshot) {
      AsyncSnapshot(data: final MermaidRender render) => _MermaidImage(
        render: render,
      ),
      AsyncSnapshot(:final Object error) => _MermaidError(error: error),
      _ => const _MermaidPlaceholder(),
    },
  );
}

/// El PNG en una caja que ya tiene su proporción: ancho hasta el del PNG
/// (o el disponible), alto derivado. El alto no depende de que la imagen
/// termine de decodificarse.
class _MermaidImage extends StatelessWidget {
  const _MermaidImage({required this.render});

  final MermaidRender render;

  @override
  Widget build(BuildContext context) => DiagramSaveBadge(
    onSave: () => savePngBytes(render.bytes, suggestedName: 'diagrama.png'),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: render.width.toDouble()),
      child: AspectRatio(
        aspectRatio: render.aspectRatio,
        child: Image.memory(render.bytes, gaplessPlayback: true),
      ),
    ),
  );
}

/// El alto que ocupa el diagrama mientras se pide por primera vez.
class _MermaidPlaceholder extends StatelessWidget {
  const _MermaidPlaceholder();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 120,
    child: Center(
      child: SizedBox(width: 120, child: LinearProgressIndicator(minHeight: 2)),
    ),
  );
}

class _MermaidError extends StatelessWidget {
  const _MermaidError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).mermaidRenderFailed('$error'),
    style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
  );
}

/// El color como lo pide mermaid.ink: `rrggbb`, sin alfa.
extension _MermaidColorHex on Color {
  String toRgbHex() =>
      toARGB32().toRadixString(16).padLeft(8, '0').substring(2);
}
