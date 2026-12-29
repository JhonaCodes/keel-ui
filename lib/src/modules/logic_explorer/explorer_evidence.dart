part of 'logic_explorer_screen.dart';

/// Last camera and navigation stack per local checkout. Never retain screenshots,
/// custom inputs, prompts or trace payloads in this cache.
final _locations =
    <
      String,
      ({
        String revision,
        String selected,
        String isolate,
        String scope,
        Matrix4 camera,
        Set<String> folded,
        Set<String> multi,
        List<({String id, String scope, Matrix4 camera})> previous,
      })
    >{};

extension _Evidence on _ExplorerState {
  void _remember() {
    if (history == null || graph.example || gitBase != null) return;
    if (_locations.length >= 16) _locations.remove(_locations.keys.first);
    _locations[graph.id] = (
      revision: graph.revision,
      selected: selected,
      isolate: isolate,
      scope: scope,
      camera: camera.value.clone(),
      folded: {...folded},
      multi: {...multi},
      previous: [...previous],
    );
    final store = KeelStore.instance;
    if (store != null) {
      unawaited(
        store
            .put('logic.camera.v1.${graph.id}', {
              'revision': graph.revision,
              'selected': selected,
              'isolate': isolate,
              'scope': scope,
              'camera': camera.value.storage.toList(),
              'folded': folded.toList(),
              'multi': multi.toList(),
              'previous': [
                for (final v in previous)
                  {
                    'id': v.id,
                    'scope': v.scope,
                    'camera': v.camera.storage.toList(),
                  },
              ],
            })
            .catchError((Object _) {}),
      );
    }
  }

  Future<void> _restore(int ticket) async {
    if (graph.example) return;
    final id = graph.id;
    if (!_locations.containsKey(id)) {
      try {
        final data = await KeelStore.instance?.get('logic.camera.v1.$id');
        if (!mounted || generation != ticket || data == null) return;
        Matrix4 matrix(dynamic values) {
          final list = List<num>.from(values).map((v) => v.toDouble()).toList();
          if (list.length != 16 || !list.every((n) => n.isFinite)) {
            throw const FormatException();
          }
          return Matrix4.fromList(list);
        }

        _locations[id] = (
          revision: data['revision'] as String,
          selected: data['selected'] as String,
          scope: data['scope'] as String,
          isolate: data['isolate'] as String,
          camera: matrix(data['camera']),
          folded: Set<String>.from(data['folded']),
          multi: Set<String>.from(data['multi']),
          previous: [
            for (final v in data['previous'] as List)
              (
                id: v['id'] as String,
                scope: v['scope'] as String,
                camera: matrix(v['camera']),
              ),
          ],
        );
      } catch (_) {
        return;
      }
    }
    final entry = _locations[graph.id];
    if (entry == null) return;
    final rev = history!.versions.lastIndexWhere(
      (v) => v.revision == entry.revision,
    );
    if (rev < 0) return;
    if (rev != index) _version(rev);
    selected = entry.selected;
    scope = entry.scope;
    isolate = entry.isolate;
    folded.addAll(entry.folded);
    multi.addAll(entry.multi);
    previous.addAll(entry.previous);
    camera.value = entry.camera;
    fitPending = false;
  }

  void _closeGit() {
    gitStamp++;
    gitBase = null;
    gitFrom = gitTo = '';
    gitBusy = false;
    branches = [];
  }

  Future<void> _refs() async {
    if (graph.example) return;
    final stamp = ++gitStamp;
    try {
      final choices = await discovery.branches();
      if (!mounted || stamp != gitStamp) return;
      change(() {
        branches = choices;
        if (choices.isEmpty) {
          notice =
              'Sin ramas Git disponibles. Podés comparar revisiones del mapa.';
        }
      });
    } catch (_) {
      if (mounted && stamp == gitStamp) {
        change(() {
          notice = 'Git no disponible para este proyecto';
        });
      }
    }
  }

  Future<void> _compareGit(String from, String to) async {
    if (from == to) return;
    final stamp = ++gitStamp;
    final local = history!.versions[index];
    change(() {
      gitBusy = true;
      notice = 'Leyendo ramas sin cambiar de checkout…';
    });
    try {
      final a = from.isEmpty ? local : await discovery.branch(from);
      if (!mounted || stamp != gitStamp) return;
      final b = to.isEmpty ? local : await discovery.branch(to);
      if (!mounted || stamp != gitStamp) return;
      if (a.id != local.id || b.id != local.id) {
        throw StateError('Scope changed');
      }
      final delta = LogicDiff.between(a, b);
      final refs = branches.isEmpty ? await discovery.branches() : branches;
      if (!mounted || stamp != gitStamp) return;
      change(() {
        branches = refs;
        gitFrom = from;
        gitTo = to;
        gitBase = a;
        graph = b;
        diff = delta;
        editing = false;
        proposal.clear();
        captureStamp++;
        capture = null;
        if (node == null || !changes.contains(selected)) {
          selected = changes.firstOrNull ?? graph.nodes.firstOrNull?.id ?? '';
        }
        fitPending = true;
        isolate = '';
        folded.clear();
        previous.clear();
        notice = delta.isEmpty
            ? 'Sin diferencias detectadas${a.partial || b.partial ? ' · mapa parcial' : ''}'
            : _impactSummary(delta, a, b);
      });
    } catch (_) {
      if (mounted && stamp == gitStamp) {
        change(() {
          notice =
              'No se pudo verificar la rama. Se conserva la comparación anterior.';
        });
      }
    } finally {
      if (mounted && stamp == gitStamp) {
        change(() {
          gitBusy = false;
        });
      }
    }
  }

  Widget _refMenu(bool start) {
    final ref = start ? gitFrom : gitTo;
    return PopupMenuButton<String>(
      enabled: !gitBusy,
      tooltip: start ? 'Rama de origen' : 'Rama de destino',
      itemBuilder: (_) => [
        for (final r in ['', ...branches])
          PopupMenuItem(
            value: r,
            enabled: r != (start ? gitTo : gitFrom),
            child: Text(r == '' ? 'Revisión del mapa' : r),
          ),
      ],
      onSelected: (r) => _compareGit(start ? r : gitFrom, start ? gitTo : r),
      child: Text(
        '  ${ref.isEmpty ? 'Mapa #${index + 1}' : ref} ▾  ',
        style: const TextStyle(color: AppColors.brass),
      ),
    );
  }

  List<Widget> _gitControls() => [
    if (branches.isNotEmpty) ...[
      const Icon(Icons.fork_right, size: 17),
      _refMenu(true),
      const Text(' → '),
      _refMenu(false),
      if (gitBase != null) ...[
        _icon(
          'Invertir ramas',
          Icons.swap_horiz,
          gitBusy ? null : () => _compareGit(gitTo, gitFrom),
        ),
        _icon(
          'Volver al mapa local',
          Icons.close,
          () => change(() => _version(index)),
        ),
      ],
    ],
    if (gitBusy)
      const SizedBox.square(
        dimension: 14,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
  ];
  String _impactSummary(LogicDiff delta, LogicGraph a, LogicGraph b) {
    final ids = _affected(delta);
    final affected = [...a.nodes, ...b.nodes].where((n) => ids.contains(n.id));
    final files = affected.map((n) => n.file).where((s) => s != '').toSet();
    final tests = affected.expand((n) => n.tests).toSet();
    return '+${delta.added.length}  −${delta.removed.length}  Δ ${delta.modified.length} nodos · +${delta.addedEdges.length}/−${delta.removedEdges.length} rutas · ${files.length} archivos · ${tests.length} referencias a pruebas${a.partial || b.partial ? ' · parcial' : ''}';
  }

  Future<void> _getCapture() async {
    final stamp = ++captureStamp;
    if (!preview ||
        graph.example ||
        history!.latest.revision != graph.revision ||
        gitBase != null) {
      return;
    }
    try {
      final image = await discovery.capture(graph);
      if (!mounted || captureStamp != stamp) return;
      change(() {
        capture = image;
      });
    } catch (_) {
      if (mounted && captureStamp == stamp) {
        change(() {
          captureStamp++;
          capture = null;
        });
      }
    }
  }

  Widget _capture() {
    final image = capture;
    if (image == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sin captura verificada para esta revisión. Se muestra el árbol de código.',
            style: TextStyle(color: AppColors.inkSoft),
          ),
          if (index == history!.versions.length - 1 && gitBase == null)
            TextButton(
              onPressed: _getCapture,
              child: const Text('Buscar captura'),
            ),
        ],
      );
    }
    final backed = {selected};
    final queue = [selected];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      for (final e in graph.edges.where((e) => e.to == id)) {
        if ([LogicEvidence.code, LogicEvidence.observed].contains(e.evidence) &&
            backed.add(e.from)) {
          queue.add(e.from);
        }
      }
    }
    return Column(
      children: [
        _strip([
          const Text('Captura verificada'),
          _icon('Actualizar captura', Icons.refresh, _getCapture),
        ]),
        AspectRatio(
          aspectRatio: image.width / image.height,
          child: LayoutBuilder(
            builder: (context, c) => Stack(
              children: [
                Positioned.fill(
                  child: Image.memory(
                    image.png,
                    fit: BoxFit.fill,
                    semanticLabel: 'Vista del proyecto',
                  ),
                ),
                for (final h in image.hotspots)
                  if (graph.node(h.nodeId) != null)
                    Positioned(
                      left: h.x * c.maxWidth,
                      top: h.y * c.maxHeight,
                      width: h.width * c.maxWidth,
                      height: h.height * c.maxHeight,
                      child: Tooltip(
                        message: graph.node(h.nodeId)!.title,
                        child: InkWell(
                          onTap: () => _isolate(h.nodeId),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.brass.withValues(
                                alpha: backed.contains(h.nodeId) ? .30 : .03,
                              ),
                              border: Border.all(
                                color: backed.contains(h.nodeId)
                                    ? AppColors.brass
                                    : activeColor,
                                width: backed.contains(h.nodeId) ? 2 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        if (image.hotspots.isEmpty) const Text('Sin componentes vinculados'),
      ],
    );
  }

  Future<void> _register() async {
    final stamp = traceGeneration;
    try {
      final location = await discovery.adapterPath(graph);
      if (!mounted || stamp != traceGeneration) return;
      change(() {
        adapter = location;
        notice =
            'Conectá el productor local al manifiesto. Esperando evidencia de esta revisión.';
      });
    } catch (_) {
      if (mounted && stamp == traceGeneration) {
        change(() {
          notice = 'No se pudo registrar el adaptador local';
        });
      }
    }
  }

  List<Widget> _liveControls() => [
    if (!graph.example &&
        gitBase == null &&
        index == history!.versions.length - 1) ...[
      if (!connected)
        TextButton(
          onPressed: _register,
          child: const Text('Vincular instrumentación'),
        ),
      if (adapter.isNotEmpty) ...[
        SelectableText(adapter),
        _icon(
          'Copiar ruta',
          Icons.copy,
          () => Clipboard.setData(ClipboardData(text: adapter)),
        ),
      ],
      _icon('Comprobar conexión', Icons.refresh, () => _mode(_Mode.live)),
    ],
  ];
}
