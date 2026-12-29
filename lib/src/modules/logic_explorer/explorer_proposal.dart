part of 'logic_explorer_screen.dart';

typedef _Request = ({
  LogicGraph original,
  String id,
  String text,
  LogicImpact impact,
});

extension _Proposal on _ExplorerState {
  String _prompt(_Request task, {required bool apply}) {
    final n = task.original.node(task.id)!;
    return [
      'Logic Explorer · $projectName · ${task.original.revision}',
      apply
          ? 'Implementá solo la propuesta aprobada, en local. No publiques nada.'
          : 'Analizá la propuesta sin editar archivos.',
      'Respetá las instrucciones de este Workspace. Usá la herramienta workspace con acción explain y el ID de regla para obtener evidencia. Si la revisión o identidad no coinciden, detenete.',
      if (widget.folder.isNotEmpty)
        'Incluí en inputs el campo folder con valor ${widget.folder}.',
      'Regla ${task.id} · ${n.file}:${n.line}. Actual: ${n.expression.isEmpty ? n.title : n.expression}.',
      'Propuesta: ${task.text}',
      'Impacto detectado: ${task.impact.files.length} archivos, ${task.impact.views.length} vistas, ${task.impact.tests.length} referencias a pruebas.',
      'Usá los perfiles bizrule disponibles para contrastar rutas, reglas y pruebas relacionadas. Verificá casos de frontera y rutas no afectadas. Informá lo que no se pudo verificar.',
    ].join('\n');
  }

  Future<void> _send(_Request task, bool apply) async {
    if (sending) return;
    final stamp = ++sendStamp;
    final project = projectKey, space = spaceKey, root = projectRoot;
    change(() {
      sending = true;
    });
    try {
      final store = ProjectsStore.instance;
      final p = store.data.projects.where((p) => p.id == project).firstOrNull;
      if (p == null || p.activeSession == null) throw StateError('session');
      final session = p.activeSession!.id;
      final baseline = (await discovery.load(refresh: true)).latest;
      if (stamp != sendStamp || !mounted) return;
      if (task.original.revision != baseline.revision ||
          task.original.sourceRevision != baseline.sourceRevision) {
        change(() {
          notice =
              'Cambió la revisión. Redescubrí el mapa y revisá la propuesta.';
        });
        return;
      }
      final binding = await WorkspaceRuntime.instance.binding(p);
      if (!mounted || stamp != sendStamp) return;
      final current = store.data.projects
          .where((p) => p.id == project)
          .firstOrNull;
      if (binding.namespace != space ||
          !binding.effectiveSpace.enableMap ||
          binding.root != root ||
          current?.activeSession?.id != session ||
          current?.workingDirectory != p.workingDirectory) {
        throw StateError('scope');
      }
      await store.sendToChannel(project, _prompt(task, apply: apply));
      if (!mounted || stamp != sendStamp) return;
      if (apply) _watch(task);
      change(() {
        notice =
            'Solicitud enviada a la sesión activa de $projectName · rigen los permisos del Workspace';
      });
    } catch (_) {
      if (mounted && stamp == sendStamp) {
        change(() {
          notice =
              'No se pudo confirmar una sesión activa del proyecto y Workspace. Abrí la sesión o copiá la solicitud.';
        });
      }
    } finally {
      if (mounted && stamp == sendStamp) {
        change(() {
          sending = false;
        });
      }
    }
  }

  void _watch(_Request task) {
    watch?.cancel();
    pending = task;
    verification = null;
    watch = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!loading && !verifying) _check();
    });
  }

  Future<void> _check() async {
    final task = pending;
    if (task == null || verifying) return;
    change(() {
      verifying = true;
    });
    try {
      final service = discovery;
      final latest = (await service.load(refresh: true)).latest;
      if (!mounted || task != pending) return;
      if (latest.sourceRevision == verification?.graph.sourceRevision) return;
      if (latest.sourceRevision == task.original.sourceRevision &&
          verification == null) {
        return;
      }
      final result = await service.verify(task.original, task.id, task.text);
      if (!mounted || task != pending) return;
      change(() {
        verification = result;
      });
      await _load(refresh: true);
      if (!mounted || task != pending) return;
      if (result.equivalent == true) watch?.cancel();
    } catch (_) {
      if (mounted && pending == task) {
        change(() {
          notice = 'No se pudo verificar el cambio. Se conserva la propuesta.';
        });
      }
    } finally {
      if (mounted && pending == task) {
        change(() {
          verifying = false;
        });
      }
    }
  }

  Widget _status() {
    final check = verification, task = pending!;
    final outside = check == null
        ? <String>{}
        : _affected(check.diff).difference(task.impact.impacted);
    return _strip([
      const Icon(Icons.auto_awesome, size: 15, color: proposalColor),
      Text(
        ' ${task.original.node(task.id)?.title} · ${check?.message ?? 'Esperando cambios locales'}',
        style: TextStyle(
          color: check?.equivalent == true ? visitedColor : proposalColor,
        ),
      ),
      if (check != null)
        Text(
          outside.isEmpty
              ? ' · Sin diferencias detectadas fuera del impacto previsto'
              : ' · ${outside.length} cambios fuera del impacto previsto',
          style: TextStyle(
            color: outside.isEmpty ? AppColors.inkSoft : AppColors.brass,
          ),
        ),
      _icon(
        'Verificar ahora',
        Icons.fact_check_outlined,
        verifying ? null : _check,
      ),
      if (check != null)
        TextButton(
          onPressed: () => change(() {
            _version(history!.versions.length - 1);
            _mode(_Mode.compare);
            final prior = history!.versions.indexWhere(
              (v) => v.revision == task.original.revision,
            );
            if (prior >= 0) {
              base = prior;
              diff = history!.compare(base, index);
            }
            selected = task.id;
            right = true;
            _focus(task.id);
          }),
          child: const Text('Revisar resultado'),
        ),
      _icon(
        'Dejar de verificar',
        Icons.close,
        () => change(() {
          watch?.cancel();
          pending = null;
          verification = null;
          verifying = false;
        }),
      ),
    ]);
  }

  List<Widget> _propose(LogicNode n) {
    final text = proposal.text.trim();
    final impact = text.isEmpty || !editing
        ? null
        : discovery.preview(graph, n.id, text);
    final task = impact == null
        ? null
        : (original: graph, id: n.id, text: text, impact: impact);
    return [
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
          maxLength: 2000,
          decoration: const InputDecoration(labelText: 'Propuesta'),
          onChanged: (_) => change(() {}),
        ),
        if (task != null && impact != null) ...[
          Text(impact.message, style: const TextStyle(color: proposalColor)),
          Text(
            'Impacto potencial · ${impact.impacted.length} nodos',
            style: const TextStyle(color: proposalColor),
          ),
          for (final entry in {
            'Archivos': impact.files,
            'Vistas': impact.views,
            'Reglas y escenarios': graph.nodes
                .where((v) => impact.impacted.contains(v.id))
                .map((v) => v.title)
                .toSet(),
            'Referencias a pruebas': impact.tests,
          }.entries)
            ExpansionTile(
              dense: true,
              tilePadding: EdgeInsets.zero,
              title: Text('${entry.key} · ${entry.value.length}'),
              children: [for (final s in entry.value) SelectableText(s)],
            ),
          if (inputs.isNotEmpty) Text(_scenario(n, impact.graph)),
          TextButton(
            onPressed: () => Clipboard.setData(
              ClipboardData(text: _prompt(task, apply: false)),
            ),
            child: const Text('Copiar solicitud para IA'),
          ),
          OutlinedButton(
            onPressed: sending ? null : () => _send(task, false),
            child: const Text('Analizar en la sesión'),
          ),
          FilledButton(
            onPressed: sending || pending != null
                ? null
                : () => _send(task, true),
            child: const Text('Aprobar y pedir edición local'),
          ),
          TextButton(
            onPressed: pending != null
                ? null
                : () => change(() => _watch(task)),
            child: const Text('Verificar edición externa'),
          ),
        ],
      ],
    ];
  }

  String _scenario(LogicNode n, LogicGraph other) {
    final b = other.node(n.id);
    if (b == null || b.expression == n.expression) {
      return 'Sin comparación de escenario verificable';
    }
    String verdict(LogicNode v) => switch (evaluate(v.expression, inputs)) {
      true => 'Sí',
      false => 'No',
      null => 'Desconocido',
    };
    return 'Con las entradas actuales · ${verdict(n)} → ${verdict(b)}';
  }
}
