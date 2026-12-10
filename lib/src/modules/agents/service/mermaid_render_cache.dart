import 'package:flutter/painting.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/mermaid_render_service.dart';
import 'package:keel_ui/src/modules/agents/model/mermaid_render.dart';
import 'package:keel_ui/src/modules/agents/service/mermaid_ink_theme.dart';

/// Los diagramas ya dibujados en esta corrida de la app.
///
/// Un mensaje que sale de la vista y vuelve —la lista del hilo construye a
/// demanda y descarta lo que queda lejos— vuelve a crear su diagrama. Sin
/// esto cada vuelta pedía el PNG de nuevo a la red, mostraba el cargador
/// de 120 px y después la imagen a su alto real: el hilo saltaba cada vez.
/// Con esto, el segundo dibujo es inmediato y ya sabe su alto.
///
/// Un pedido que falla no se queda: el próximo intento vuelve a pedirlo.
///
/// Solo llegan acá los diagramas que no se dibujan en la app (todo lo que
/// no es un flowchart): se piden con el tema oscuro de Keel.
class MermaidRenderCache {
  static const _capacity = 48;

  final _pending = <MermaidRenderKey, Future<MermaidRender>>{};

  /// En orden de llegada: el primero es el más viejo, el que sale al pasar
  /// del tope.
  final _ready = <MermaidRenderKey, MermaidRender>{};

  /// El diagrama, si ya está listo: sin esperar un frame.
  MermaidRender? readyFor(MermaidRenderKey key) => _ready[key];

  Future<MermaidRender> render(MermaidRenderKey key) =>
      _pending.putIfAbsent(key, () => _load(key));

  Future<MermaidRender> _load(MermaidRenderKey key) async {
    try {
      final bytes = await renderMermaidPng(
        key.code.toMermaidInkPayload(),
        dark: key.dark,
        backgroundHex: key.backgroundHex,
      );
      final image = await decodeImageFromList(bytes);
      final render = MermaidRender(
        bytes: bytes,
        width: image.width,
        height: image.height,
      );
      image.dispose();
      _remember(key, render);
      return render;
    } on Object {
      // Se olvida para que se pueda reintentar; el error sigue hasta el
      // widget, que lo muestra.
      _pending.remove(key);
      rethrow;
    }
  }

  void _remember(MermaidRenderKey key, MermaidRender render) {
    _ready[key] = render;
    if (_ready.length <= _capacity) return;
    final oldest = _ready.keys.first;
    _ready.remove(oldest);
    _pending.remove(oldest);
  }
}

/// Un solo caché para toda la app, del lado de la UI.
mixin MermaidRenderService {
  static final ReactiveNotifier<MermaidRenderCache> cache =
      ReactiveNotifier<MermaidRenderCache>(MermaidRenderCache.new);
}
