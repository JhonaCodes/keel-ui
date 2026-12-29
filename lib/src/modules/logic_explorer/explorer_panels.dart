part of 'logic_explorer_screen.dart';

Widget _strip(List<Widget> children) => Container(
  width: double.infinity,
  decoration: const BoxDecoration(
    color: AppColors.panel,
    border: Border(bottom: BorderSide(color: AppColors.rule)),
  ),
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
  child: SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(children: children),
  ),
);
Widget _icon(
  String hint,
  IconData icon,
  VoidCallback? tap, [
  bool active = false,
]) => IconButton(
  tooltip: hint,
  iconSize: 18,
  visualDensity: VisualDensity.compact,
  icon: Icon(icon),
  onPressed: tap,
  color: active ? AppColors.brass : AppColors.inkSoft,
);
Widget _choice(String label, bool active, VoidCallback tap) => TextButton(
  style: TextButton.styleFrom(
    backgroundColor: active ? AppColors.brass.withValues(alpha: .13) : null,
    foregroundColor: active ? AppColors.brass : AppColors.inkSoft,
  ),
  onPressed: tap,
  child: Text(label),
);
String _date(LogicGraph g) => g.date == null
    ? 'Fecha desconocida'
    : DateFormat('dd/MM/yy HH:mm').format(g.date!.toLocal());
String _scopeOf(String scope, LogicNode n) => switch (scope) {
  'Módulo' => n.module,
  'Vista' => '${n.module}/${n.view}',
  'Regla' => n.id,
  _ => '',
};

extension _Panels on _ExplorerState {
  Widget _grip(bool left) => MouseRegion(
    cursor: SystemMouseCursors.resizeColumn,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => change(() {
        if (left) {
          leftWidth = (leftWidth + d.delta.dx).clamp(160, 400);
        } else {
          rightWidth = (rightWidth - d.delta.dx).clamp(200, 460);
        }
      }),
      child: const SizedBox(width: 6, child: VerticalDivider(width: 1)),
    ),
  );
  List<Widget> _parameters() => [
    const Text('  Aislado · '),
    if (graph.example) ...[
      SizedBox(
        width: 90,
        child: TextField(
          controller: amount,
          decoration: const InputDecoration(prefixText: r'$ ', isDense: true),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
          ],
          onChanged: (_) => change(_simulate),
        ),
      ),
      Checkbox(
        value: budget,
        onChanged: (v) => change(() {
          budget = v!;
          _simulate();
        }),
      ),
      const Text('Presupuesto'),
    ] else
      SizedBox(
        width: 170,
        child: TextField(
          controller: parameters,
          decoration: const InputDecoration(
            labelText: 'Entradas JSON',
            isDense: true,
          ),
          onSubmitted: (_) => change(_simulate),
        ),
      ),
    _icon(
      'Evaluar desde la selección',
      Icons.playlist_play,
      () => change(_simulate),
    ),
  ];
  Widget _tracePicker() => PopupMenuButton<LogicTrace>(
    tooltip: 'Trazas',
    onSelected: traceSelected,
    itemBuilder: (_) => [
      for (final t in traces) PopupMenuItem(value: t, child: Text(t.id)),
    ],
    child: const Text('  Trazas ▾'),
  );
  Set<String> _affected(LogicDiff d) => {
    ...d.modified,
    ...d.added,
    ...d.removed,
    for (final e in [...d.addedEdges, ...d.removedEdges]) ...{e.from, e.to},
  };
  List<String> _inScope(int before, int after, LogicDiff d) {
    final h = history!;
    final ids = _affected(d);
    if (node == null || scope.isEmpty) return ids.toList();
    final selectedScope = _scopeOf(scope, node!);
    return [
      for (final n in [...h.versions[before].nodes, ...h.versions[after].nodes])
        if (ids.contains(n.id) && _scopeOf(scope, n) == selectedScope) n.id,
    ];
  }

  String _summary(int a, int b, LogicDiff delta) {
    final versions = history!.versions;
    final ids = _inScope(a, b, delta);
    if (ids.isEmpty) return 'Sin cambios comprobados en el ámbito';
    final id = ids.first;
    final before = versions[a].node(id), after = versions[b].node(id);
    if (after == null) return '− ${before?.title ?? id}';
    if (before == null) return '+ ${after.title}';
    if (graph.example && id == 'limit') {
      final v = int.tryParse(amount.text) ?? 8400;
      String approver(LogicNode n) => !budget
          ? 'Devolver'
          : evaluate(n.expression, {'amount': v}) == true
          ? 'Gerencia'
          : 'Jefe de área';
      return '${before.title} → ${after.title}  ·  ${money(v)}  ${approver(before)} → ${approver(after)}';
    }
    if (before.expression != after.expression) {
      return '${before.expression} → ${after.expression}';
    }
    return '${after.title} · Δ ${delta.modified.length}  +${delta.addedEdges.length} / −${delta.removedEdges.length} rutas';
  }

  Widget _changes() {
    final h = history!, last = history!.versions.length - 1;
    final revisions = <int>[0];
    for (int i = 1; i <= last; i++) {
      if (_inScope(i - 1, i, h.compare(i - 1, i)).isNotEmpty) revisions.add(i);
    }
    final latest = revisions.last;
    final current = revisions.lastWhere((i) => i <= index);
    final position = revisions.indexOf(current);
    final d = h.compare(math.max(0, latest - 1), latest);
    final latestText = latest == 0
        ? 'Sin versión previa con evidencia'
        : _summary(latest - 1, latest, d);
    void jump() {
      change(() {
        _version(last);
        if (latest > 0) {
          final id = _inScope(latest - 1, latest, d).firstOrNull;
          if (id != null) {
            selected = id;
            folded.clear();
            isolate = '';
            previous.clear();
            _focus(id);
          }
        }
      });
    }

    return Column(
      children: [
        _strip([
          TextButton.icon(
            onPressed: jump,
            icon: const Icon(Icons.update, size: 16),
            label: const Text('Último cambio'),
          ),
          Text(latestText, style: const TextStyle(color: AppColors.ink)),
          Text(
            '   ${_date(h.versions[latest])}  ${h.versions[latest].author ?? ''}',
            style: const TextStyle(color: AppColors.inkSoft),
          ),
        ]),
        _strip([
          DropdownButton<String>(
            value: scope,
            items: [
              for (final s in ['', 'Módulo', 'Vista', 'Regla'])
                DropdownMenuItem(
                  value: s,
                  child: Text(s.isEmpty ? 'Proyecto' : s),
                ),
            ],
            onChanged: (s) => change(() {
              scope = s!;
            }),
          ),
          _icon(
            'Anterior',
            Icons.chevron_left,
            position > 0
                ? () => change(() => _version(revisions[position - 1]))
                : null,
          ),
          PopupMenuButton<int>(
            tooltip: 'Cambios de negocio',
            onSelected: (v) => change(() => _version(v)),
            itemBuilder: (_) => [
              for (final i in revisions.reversed)
                PopupMenuItem(
                  value: i,
                  child: Text(
                    '${_date(h.versions[i])} · ${i == 0 ? 'Base' : _summary(i - 1, i, h.compare(i - 1, i))}',
                  ),
                ),
            ],
            child: Text('${position + 1}/${revisions.length} ▾'),
          ),
          _icon(
            'Siguiente',
            Icons.chevron_right,
            position + 1 < revisions.length
                ? () => change(() => _version(revisions[position + 1]))
                : null,
          ),
          if (index != last)
            TextButton(onPressed: jump, child: const Text('Ir al último')),
          Text(
            index == last
                ? 'Vigente'
                : 'Histórica · ${_date(graph)} ${graph.author ?? ''}',
            style: TextStyle(
              color: index == last ? visitedColor : AppColors.brass,
            ),
          ),
          if (mode == _Mode.compare && index > 0)
            DropdownButton<int>(
              value: base,
              items: [
                for (int i = 0; i < index; i++)
                  DropdownMenuItem(value: i, child: Text(' vs. #${i + 1}')),
              ],
              onChanged: (v) => change(() {
                base = v!;
                diff = h.compare(base, index);
              }),
            ),
          if (index != last || mode == _Mode.compare)
            Text(
              '  ·  ${index == 0 ? 'Base sin versión previa' : _summary(base, index, diff)}',
            ),
        ]),
      ],
    );
  }

  Widget _tree() {
    final groups = <String, Map<String, List<LogicNode>>>{};
    final marked = changes;
    final affected = preview
        ? related(graph, selected, reverse: true)
        : <String>{};
    for (final n in graph.nodes) {
      if (!'${n.title} ${n.id} ${n.module} ${n.view}'.toLowerCase().contains(
        query,
      )) {
        continue;
      }
      ((groups[n.module] ??= {})[n.view] ??= []).add(n);
    }
    String label(String name, Iterable<LogicNode> nodes) =>
        '${nodes.any((n) => marked.contains(n.id)) ? 'Δ ' : ''}${name.isEmpty ? 'General' : name}';
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        TextField(
          decoration: const InputDecoration(
            hintText: 'Buscar',
            prefixIcon: Icon(Icons.search, size: 16),
            isDense: true,
          ),
          onChanged: (v) => change(() {
            query = v.toLowerCase();
          }),
        ),
        _choice(
          'Vista fraccionada',
          preview,
          () => change(() {
            preview = !preview;
          }),
        ),
        if (preview && graph.example)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Solicitud de compra',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('Total · ${money(int.tryParse(amount.text) ?? 0)}'),
                  _choice(
                    'Enviar solicitud',
                    related(graph, 'purchase').contains(selected),
                    () => _isolate('purchase'),
                  ),
                ],
              ),
            ),
          ),
        if (preview && !graph.example)
          const Text(
            'Estructura detectada en código',
            style: TextStyle(color: AppColors.inkSoft),
          ),
        for (final group in groups.entries)
          ExpansionTile(
            key: ValueKey((group.key, query, preview)),
            initiallyExpanded: groups.length <= 3 || query != '',
            tilePadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              label(group.key, group.value.values.expand((v) => v)),
              overflow: TextOverflow.ellipsis,
            ),
            children: [
              for (final view in group.value.entries)
                ExpansionTile(
                  initiallyExpanded: group.value.length <= 2 || query != '',
                  dense: true,
                  tilePadding: const EdgeInsets.only(left: 8),
                  title: Text(
                    label(view.key, view.value),
                    overflow: TextOverflow.ellipsis,
                  ),
                  children: [
                    for (final n in view.value)
                      if (!preview ||
                          graph.example ||
                          [
                            LogicKind.component,
                            LogicKind.view,
                            LogicKind.event,
                          ].contains(n.kind))
                        ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.only(left: 12),
                          horizontalTitleGap: 4,
                          minLeadingWidth: 18,
                          leading: Icon(kindIcon(n.kind), size: 16),
                          selected:
                              selected == n.id ||
                              preview && affected.contains(n.id),
                          title: Text(
                            label(n.title, [n]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            if (preview) {
                              _isolate(n.id);
                            } else {
                              change(() {
                                folded.clear();
                                isolate = '';
                                previous.clear();
                              });
                              _select(n.id, focus: true);
                            }
                          },
                        ),
                  ],
                ),
            ],
          ),
        Text(
          '${graph.filesScanned} archivos · ${graph.nodes.length} nodos',
          style: const TextStyle(color: AppColors.inkSoft),
        ),
        for (final w in graph.warnings)
          Text(w, style: const TextStyle(color: AppColors.brass)),
      ],
    );
  }

  Widget _inspector() {
    final n = node!;
    final deps = related(graph, n.id);
    final touched = graph.nodes.where((v) => deps.contains(v.id));
    final reached = player.run.through(player.data).contains(n.id);
    final old = history!.versions[base].node(n.id);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Wrap(
          children: [
            _choice(
              'Negocio',
              !technical,
              () => change(() {
                technical = false;
              }),
            ),
            _choice(
              'Técnico',
              technical,
              () => change(() {
                technical = true;
              }),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          n.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        Text(
          '${n.kind.name} · ${n.evidence.name}',
          style: const TextStyle(color: AppColors.brass),
        ),
        const SizedBox(height: 8),
        if (n.description.isNotEmpty) Text(n.description),
        if (diff.modified.contains(n.id) && old != null)
          Text(
            'Antes · ${old.expression.isEmpty ? old.title : old.expression}',
            style: const TextStyle(color: AppColors.errInk),
          ),
        if (n.expression.isNotEmpty)
          SelectableText(
            n.expression,
            style: const TextStyle(color: activeColor),
          ),
        if (mode == _Mode.simulate && reached) ...[
          Text('Entradas · $inputs'),
          Text(
            'Resultado · ${player.run.decisions[n.id] ?? 'Recorrido'}',
            style: const TextStyle(color: visitedColor),
          ),
        ],
        if (technical) ...[
          const Divider(),
          SelectableText(n.id),
          SelectableText('Revisión · ${graph.revision}'),
          if (n.file.isNotEmpty) ...[
            SelectableText('${n.file}:${n.line ?? 1}'),
            if (index == history!.versions.length - 1 &&
                !diff.removed.contains(n.id))
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Abrir código'),
                children: [
                  FutureBuilder<String>(
                    key: ValueKey((projectRoot, n.id, graph.sourceRevision)),
                    future: _snippet(projectRoot, n),
                    builder: (_, s) => SelectableText(s.data ?? '…'),
                  ),
                ],
              ),
          ],
          Text('Pruebas asociadas · ${n.tests.length}'),
          for (final test in n.tests) SelectableText(test),
        ],
        const Divider(),
        Wrap(
          children: [
            _icon('Aislar', Icons.center_focus_strong, () => _isolate(n.id)),
            _icon(
              'Contraer o expandir rama',
              Icons.account_tree,
              () => change(() {
                if (!folded.add(n.id)) folded.remove(n.id);
                fitPending = true;
              }),
              folded.contains(n.id),
            ),
            _icon(
              'Punto de pausa',
              Icons.stop_circle_outlined,
              () => change(() {
                if (!player.breaks.add(n.id)) player.breaks.remove(n.id);
              }),
              player.breaks.contains(n.id),
            ),
          ],
        ),
        const Text('Conexiones', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final e in [...graph.edges, ...diff.removedEdges])
          if (e.from == n.id || e.to == n.id) _link(e, n),
        if (!graph.example &&
            !diff.removed.contains(n.id) &&
            index == history!.versions.length - 1) ...[
          const Divider(),
          _choice(
            'Solicitar cambio a IA',
            editing,
            () => change(() {
              editing = !editing;
            }),
          ),
          if (editing) ...[
            Text('Actual · ${n.expression.isEmpty ? n.title : n.expression}'),
            TextField(
              controller: proposal,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Propuesta'),
              onChanged: (_) => change(() {}),
            ),
            Text(
              'Impacto potencial · ${deps.length} nodos',
              style: const TextStyle(color: proposalColor),
            ),
            for (final s in {
              for (final v in touched) ...[v.view, v.file, ...v.tests],
            })
              if (s != '') Text(s),
            FilledButton(
              onPressed: proposal.text.trim().isEmpty
                  ? null
                  : () async {
                      final request =
                          'Proyecto $projectName. Analizá sin editar. Regla ${n.id} en ${n.file}:${n.line}. Actual: ${n.expression}. Propuesta: ${proposal.text}. Compará impacto en archivos, vistas, reglas, escenarios y pruebas. Tras una implementación aprobada habrá que redescubrir y verificar equivalencia.';
                      await Clipboard.setData(ClipboardData(text: request));
                      if (!mounted) return;
                      change(() {
                        editing = false;
                        proposal.clear();
                        notice =
                            'Solicitud copiada · pegala en la sesión del proyecto';
                      });
                    },
              child: const Text('Copiar solicitud para IA'),
            ),
          ],
        ],
      ],
    );
  }

  Widget _link(LogicEdge e, LogicNode n) {
    final id = e.from == n.id ? e.to : e.from;
    final text =
        graph.node(id)?.title ?? history!.versions[base].node(id)?.title ?? id;
    final prefix = diff.removedEdges.contains(e)
        ? '− '
        : diff.addedEdges.contains(e)
        ? '+ '
        : '';
    return TextButton(
      onPressed: () => _select(id, focus: true),
      child: Text(
        '$prefix${e.from == n.id ? '→' : '←'} ${e.label} $text · ${e.evidence.name}',
      ),
    );
  }
}

Future<String> _snippet(String root, LogicNode n) async {
  try {
    final canonical = await Directory(root).resolveSymbolicLinks();
    final target = await File(path.join(root, n.file)).resolveSymbolicLinks();
    if (!path.isWithin(canonical, target) || !target.endsWith('.dart')) {
      return 'Fuente no disponible';
    }
    final file = File(target);
    if (await file.length() > 2000000) return 'Archivo demasiado grande';
    final lines = await file.readAsLines();
    final line = n.line ?? 1;
    return [
      for (
        int i = math.max(1, line - 3);
        i <= math.min(lines.length, line + 6);
        i++
      )
        '$i  ${lines[i - 1]}',
    ].join('\n');
  } catch (_) {
    return 'Fuente no disponible';
  }
}
