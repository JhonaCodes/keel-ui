import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/model/mermaid_render.dart';
import 'package:keel_ui/src/modules/agents/service/mermaid_ink_theme.dart';
import 'package:keel_ui/src/modules/agents/service/mermaid_render_cache.dart';

/// Un bloque ```mermaid dibujado, en una tarjeta del hilo.
///
/// Un flowchart se dibuja acá ([FlowchartView]), con la letra y los colores
/// de la app. Todo lo demás —secuencia, clases, estados, gantt, torta— o un
/// flowchart que el lector propio no entiende, va por la imagen de
/// mermaid.ink con el tema oscuro de Keel, en la misma tarjeta: entera a lo
/// ancho, con alto máximo y «ampliar».
///
/// El código se lee una vez al montarse y queda recordado
/// ([FlowchartSceneCache]): no se lee en `build()`.
class MermaidDiagram extends StatefulWidget {
  const MermaidDiagram({super.key, required this.code, this.title = ''});

  final String code;

  /// El título de la tarjeta, si lo trae la cerca; si no, el del
  /// frontmatter `title:` del código, o «Diagrama».
  final String title;

  @override
  State<MermaidDiagram> createState() => _MermaidDiagramState();
}

class _MermaidDiagramState extends State<MermaidDiagram> {
  late MermaidDiagramSource _source = _sourceOf(widget);

  static MermaidDiagramSource _sourceOf(MermaidDiagram diagram) {
    final source = FlowchartSceneService.cache.notifier.sourceOf(diagram.code);
    return diagram.title.isEmpty
        ? source
        : source.copyWith(title: diagram.title);
  }

  @override
  void didUpdateWidget(MermaidDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code || oldWidget.title != widget.title) {
      _source = _sourceOf(widget);
    }
  }

  @override
  Widget build(BuildContext context) => switch (_source.flowchart) {
    final FlowchartGraph graph => FlowchartView(
      graph: graph,
      title: _source.title,
      source: _source.code,
    ),
    null => _MermaidImageDiagram(source: _source),
  };
}

/// El diagrama como imagen de mermaid.ink.
///
/// El alto es estable a propósito, porque el diagrama vive dentro de un hilo
/// que se desplaza: mientras se dibuja ocupa un alto fijo, y apenas llega ya
/// sabe su tamaño ([MermaidRender]) y lo reserva antes de pintar el PNG, en
/// vez de pasar por un frame de alto cero mientras la imagen se decodifica.
/// Un diagrama que ya se dibujó en esta corrida sale del caché
/// ([MermaidRenderService]) en el primer frame, a su alto final: volver a
/// pasar por un mensaje no mueve el scroll.
class _MermaidImageDiagram extends StatefulWidget {
  const _MermaidImageDiagram({required this.source});

  final MermaidDiagramSource source;

  @override
  State<_MermaidImageDiagram> createState() => _MermaidImageDiagramState();
}

class _MermaidImageDiagramState extends State<_MermaidImageDiagram> {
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
  void didUpdateWidget(_MermaidImageDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) _resolve();
  }

  void _resolve() {
    final key = (
      code: widget.source.code,
      dark: Theme.of(context).brightness == Brightness.dark,
      backgroundHex: FlowchartTones.canvas.toRgbHex(),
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
      AsyncSnapshot(data: final MermaidRender render) => DiagramCard(
        title: widget.source.title,
        source: widget.source.code,
        natural: render.size,
        pngBytes: render.bytes,
        child: Image.memory(
          render.bytes,
          gaplessPlayback: true,
          filterQuality: .medium,
        ),
      ),
      AsyncSnapshot(:final Object error) => _MermaidError(error: error),
      _ => const _MermaidPlaceholder(),
    },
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
    style: const TextStyle(color: AppColors.removed, fontSize: 12),
  );
}
