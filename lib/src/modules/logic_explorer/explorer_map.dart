part of 'logic_explorer_screen.dart';

extension _MapView on _ExplorerState {
  void _center(Offset point, double scale) {
    final k = scale.clamp(.04, 3.0);
    camera.value = Matrix4.identity()
      ..translateByDouble(
        viewport.width / 2 - point.dx * k,
        viewport.height / 2 - point.dy * k,
        0,
        1,
      )
      ..scaleByDouble(k, k, 1, 1);
  }

  void _fit() {
    final h = math.max(30.0, viewport.height - (playback ? 104 : 52));
    final k = math.min(
      1.1,
      math.min(viewport.width / layout.size.width, h / layout.size.height),
    );
    _center(
      layout.size.center(Offset.zero) + Offset(0, playback ? 10 / k : -18 / k),
      k,
    );
  }

  void _zoom(double factor) => _center(
    camera.toScene(viewport.center(Offset.zero)),
    camera.value.getMaxScaleOnAxis() * factor,
  );
  void _focus(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || history == null || listView || viewport.isEmpty) return;
      final r = layout.nodes[id];
      if (r != null) {
        _center(r.center, math.max(.85, camera.value.getMaxScaleOnAxis()));
      }
    });
  }

  Widget _map() {
    final nodes = [
      ...graph.nodes,
      for (final n in baseline.nodes)
        if (diff.removed.contains(n.id)) n,
    ];
    if (nodes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            [
              'Sin reglas detectadas',
              '${graph.filesScanned} archivos analizados',
              ...graph.warnings,
            ].join('\n'),
          ),
        ),
      );
    }
    final visible = isolate == ''
        ? nodes.map((n) => n.id).toSet()
        : {
            ...related(graph, isolate),
            ...related(graph, isolate, reverse: true),
          };
    for (final id in folded) {
      visible.removeAll(related(graph, id)..remove(id));
    }
    final items = nodes.where((n) => visible.contains(n.id)).toList();
    if (listView) {
      final links = <String, List<String>>{};
      for (final e in [...graph.edges, ...diff.removedEdges]) {
        (links[e.from] ??= []).add(
          '${e.label} → ${graph.node(e.to)?.title ?? baseline.node(e.to)?.title ?? e.to} · ${e.evidence.name}',
        );
      }
      final marked = changes;
      return Column(
        children: [
          _strip([
            _icon(
              'Volver al lienzo',
              Icons.account_tree_outlined,
              () => change(() {
                listView = false;
                fitPending = true;
              }),
            ),
            Text('Lista de reglas · ${items.length} nodos'),
          ]),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) {
                final n = items[i];
                return ListTile(
                  selected: n.id == selected,
                  leading: Icon(kindIcon(n.kind)),
                  title: Text('${marked.contains(n.id) ? 'Δ ' : ''}${n.title}'),
                  subtitle: Text(
                    [
                      n.evidence.name,
                      if (n.expression.isNotEmpty) n.expression,
                      ...?links[n.id],
                    ].join(' · '),
                  ),
                  onTap: () => _select(n.id),
                );
              },
            ),
          ),
          if (playback && player.run.frames.isNotEmpty) _player(),
        ],
      );
    }
    if (items.length > 90) {
      final priority = {
        selected,
        ...multi,
        ...changes,
        ...related(graph, selected),
        ...related(graph, selected, reverse: true),
      };
      items.sort(
        (a, b) => (priority.contains(a.id) ? 0 : 1).compareTo(
          priority.contains(b.id) ? 0 : 1,
        ),
      );
      final chosen = {
        selected,
        ...multi,
        ...priority,
        ...items.map((n) => n.id),
      }.where(visible.contains).take(90).toSet();
      items.removeWhere((n) => !chosen.contains(n.id));
    }
    final edges = [...graph.edges, ...diff.removedEdges];
    layout = GraphLayout(items, edges);
    final active = player.current, seen = player.run.through(player.data);
    final added = diff.addedEdges.map((e) => e.key).toSet(),
        removed = diff.removedEdges.map((e) => e.key).toSet();
    final marked = changes;
    return LayoutBuilder(
      builder: (context, c) {
        viewport = c.biggest;
        if (fitPending) {
          fitPending = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && history != null) _fit();
          });
        }
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: CustomPaint(painter: DotPainter())),
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: camera,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                minScale: .04,
                maxScale: 3,
                child: SizedBox.fromSize(
                  size: layout.size,
                  child: CustomPaint(
                    painter: LinkPainter(
                      layout,
                      edges,
                      player.run,
                      player.data,
                      pulse,
                      !MediaQuery.disableAnimationsOf(context),
                      added,
                      removed,
                      marked,
                    ),
                    child: Stack(
                      children: [
                        for (final n in items)
                          Positioned.fromRect(
                            rect: layout.nodes[n.id]!,
                            child: _card(
                              n,
                              seen.contains(n.id),
                              active.contains(n.id),
                              marked.contains(n.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              left: 5,
              right: 5,
              child: _strip([
                _icon('Alejar', Icons.remove, () => _zoom(.83)),
                _icon('Acercar', Icons.add, () => _zoom(1.2)),
                _icon('Ajustar mapa', Icons.fit_screen_outlined, _fit),
                _icon(
                  'Aislar dependencias',
                  Icons.filter_center_focus,
                  selected == '' ? null : () => _isolate(selected),
                ),
                if (previous.isNotEmpty)
                  _icon('Volver al flujo', Icons.undo, _back),
                if (folded.isNotEmpty)
                  TextButton(
                    onPressed: () => change(() {
                      folded.clear();
                      fitPending = true;
                    }),
                    child: const Text('Expandir'),
                  ),
                Text(
                  '${items.length}/${nodes.length} nodos${graph.partial ? ' · parcial' : ''}',
                ),
                if (multi.isNotEmpty) Text('  · ${multi.length} seleccionados'),
              ]),
            ),
            if (viewport.width > 415 && viewport.height > 300)
              Positioned(
                right: 10,
                bottom: playback ? 68 : 10,
                child: GestureDetector(
                  onTapDown: (d) => _center(
                    Offset(
                      d.localPosition.dx / 82 * layout.size.width,
                      d.localPosition.dy / 92 * layout.size.height,
                    ),
                    camera.value.getMaxScaleOnAxis(),
                  ),
                  child: ColoredBox(
                    color: AppColors.panel,
                    child: CustomPaint(
                      size: const Size(82, 92),
                      painter: MiniPainter(layout, camera, viewport, selected),
                    ),
                  ),
                ),
              ),
            if (playback && player.run.frames.isNotEmpty)
              Positioned(bottom: 6, left: 5, right: 5, child: _player()),
          ],
        );
      },
    );
  }

  Widget _card(LogicNode n, bool seen, bool active, bool changed) {
    final id = n.id;
    final chosen = selected == id || multi.contains(id);
    final error = seen && player.run.errors.contains(id);
    final tint = editing && proposal.text.trim().isNotEmpty && selected == id
        ? proposalColor
        : error || diff.removed.contains(id)
        ? AppColors.errInk
        : active
        ? activeColor
        : seen || diff.added.contains(id)
        ? visitedColor
        : changed
        ? AppColors.brass
        : AppColors.inkSoft;
    final prefix = diff.removed.contains(id)
        ? '− '
        : diff.added.contains(id)
        ? '+ '
        : changed
        ? 'Δ '
        : '';
    final hidden = folded.contains(id);
    if (hidden && related(graph, id).any(changes.contains)) {
      changed = true;
    }
    final tag = hidden
        ? (changed ? 'Δ en rama oculta' : '… rama oculta')
        : seen && player.run.decisions.containsKey(id)
        ? (player.run.decisions[id]! ? 'Sí' : 'No')
        : n.id == 'purchase' && graph.example
        ? money(int.tryParse(amount.text) ?? 0)
        : n.kind.name;
    return Tooltip(
      message:
          '${n.title}\n${n.description}\nDoble clic para aislar · Mayús para sumar',
      child: Material(
        color: AppColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: chosen ? AppColors.brass : tint,
            width: chosen ? 2.4 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => _select(id),
          onDoubleTap: () => _isolate(id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      error
                          ? Icons.warning
                          : seen && !active
                          ? Icons.check_circle_outline
                          : kindIcon(n.kind),
                      color: tint,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$prefix$tag',
                        style: TextStyle(fontSize: 12, color: tint),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (player.breaks.contains(id))
                      const Icon(
                        Icons.stop_circle,
                        color: AppColors.errInk,
                        size: 14,
                      ),
                    if (n.evidence == LogicEvidence.inferred ||
                        n.evidence == LogicEvidence.pending)
                      const Text('?'),
                  ],
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: Text(
                    n.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      height: 1.18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _player() {
    final nextCondition = player.run.frames.indexWhere(
      (f) => f.any(player.run.decisions.containsKey),
      player.data + 1,
    );
    return _strip([
      _icon('Reiniciar', Icons.replay, () => _seek(0)),
      _icon(
        'Paso anterior',
        Icons.skip_previous,
        player.data > 0 ? () => _seek(player.data - 1) : null,
      ),
      _icon(
        playing ? 'Pausar' : 'Reproducir',
        playing ? Icons.pause : Icons.play_arrow,
        player.last > 0 ? _play : null,
        true,
      ),
      _icon(
        'Paso siguiente',
        Icons.skip_next,
        player.data < player.last ? () => _seek(player.data + 1) : null,
      ),
      Text('${player.data + 1}/${player.last + 1}'),
      SizedBox(
        width: 108,
        child: Slider(
          min: 0,
          max: math.max(1, player.last.toDouble()),
          value: player.data.toDouble(),
          onChanged: (v) => _seek(v.round()),
        ),
      ),
      DropdownButton<double>(
        value: speed,
        items: [
          for (final s in [.5, 1.0, 2.0, 4.0])
            DropdownMenuItem(value: s, child: Text('$s×')),
        ],
        onChanged: (s) => change(() {
          speed = s!;
          pulse.duration = Duration(milliseconds: (1100 / s).round());
        }),
      ),
      _icon(
        'Saltar a condición',
        Icons.alt_route,
        nextCondition < 0 ? null : () => _seek(nextCondition),
      ),
      _icon(
        'Seguir nodo',
        Icons.gps_fixed,
        () => change(() {
          follow = !follow;
          _follow();
        }),
        follow,
      ),
      _icon(
        'Pausar en errores',
        Icons.error_outline,
        () => change(() {
          player.pauseOnError = !player.pauseOnError;
        }),
        player.pauseOnError,
      ),
    ]);
  }
}
