part of '../keel_node.dart';

/// Route explicit delegation before starting a provider. Questions and
/// ambiguous scopes are left to Keel AI and its supervisor tool.
class SupervisorChat {
  static final instance = SupervisorChat(DesktopSupervisor.instance);
  final DesktopSupervisor vm;
  SupervisorChat(this.vm);

  static bool requestsMerge(String text) =>
      RegExp(r'\bauto[ -]?merge\b', caseSensitive: false).hasMatch(text) &&
      !RegExp(
        r'\b(no|sin|without|never|nunca|excepto|evita)\b',
        caseSensitive: false,
      ).hasMatch(text);

  static bool delegates(String text) {
    final s = text.toLowerCase();
    return RegExp(
          r'\b(modo|inicia|activa|lanza|start|usa|ejecuta|pon)\s+(?:el\s+)?(?:supervisor|supervior|supervis[oó]r)\b',
        ).hasMatch(s) &&
        !RegExp(
          r'[?¿`"]|\b(no|sin|cómo|como|explica|dijo|dije|ejemplo|simula|pausa|det[eé]n|cancelar|planifica|despu[eé]s|mañana|hasta las|a las)\b',
        ).hasMatch(s);
  }

  List<Project> scope(String text) {
    final s = text.toLowerCase();
    bool named(String name) =>
        name.trim().isNotEmpty &&
        RegExp(
          '(?:^|[^a-z0-9])${RegExp.escape(name.toLowerCase())}(?![a-z0-9])',
        ).hasMatch(s);
    final groups = vm.groups.where((g) => named(g.name)).toList();
    final direct = vm.projects.where((p) => named(p.name)).toList();
    if (groups.length > 1) return [];
    if (groups.isEmpty) {
      return direct.where((p) => p.name.contains('-')).toList();
    }
    final group = groups.single;
    final members = vm.projects
        .where((p) => group.memberIds.contains(p.id))
        .toList();
    final parts = <String>[
      if (RegExp(r'\b(api|backend)\b').hasMatch(s)) 'api',
      if (RegExp(r'\b(app|mobile|m[oó]vil)\b').hasMatch(s)) 'app',
      if (RegExp(r'\b(doc|docs|documentaci[oó]n)\b').hasMatch(s)) 'doc',
    ];
    if (parts.isEmpty) return direct;
    final found = <Project>[];
    for (final part in parts) {
      final matches = members
          .where((p) => p.name.toLowerCase().endsWith('-$part'))
          .toList();
      if (matches.length != 1) return [];
      found.add(matches.single);
    }
    return {
      ...found,
      ...direct.where((p) => group.memberIds.contains(p.id)),
    }.toList();
  }

  Future<String?> route(String text) async {
    if (!delegates(text)) return null;
    final targets = scope(text);
    if (targets.isEmpty) return null;
    try {
      final result = await command({
        'action': 'start',
        'goal': text,
        'projects': targets.map((p) => p.name).toList(),
        'automerge': requestsMerge(text),
        'queue': ?SupervisorQueue.detect(text),
        'parallel':
            RegExp(
              r'\b(una sola|una a la vez|1 sesi[oó]n|de a uno)\b',
              caseSensitive: false,
            ).hasMatch(text)
            ? 1
            : 2,
      });
      return summary(result['id']);
    } catch (e) {
      return 'Supervisor · $e';
    }
  }

  String name(String id) =>
      vm.projects.where((p) => p.id == id).firstOrNull?.name ?? id;
  String summary([String? id]) {
    final runs = vm._fleet?.runs ?? [vm];
    final selected = runs.where((r) => id == null ? r.active : r.id == id);
    return [
      if (selected.isEmpty)
        'Supervisor · ${runs.where((r) => r.active).length} activos',
      for (final run in selected.take(8)) ...[
        '${run.title} · ${run.id} · ${run.status} · ${run.occupied}/${run.parallel} · hasta ${run.until?.toLocal()}',
        if (run.objectives.any((o) => o.delivery == 'merge'))
          'Worktrees independientes · PR y automerge con verificaciones',
        for (final j in run.jobs)
          if (SupervisorQueue.of(j).isNotEmpty)
            '${name(j['project'])} · ${SupervisorQueue.of(j).where(SupervisorQueue.settled).length}/${SupervisorQueue.of(j).length} tareas\n${SupervisorQueue.summary(j)}'
          else
            "${name(j['project'])} · ${j['phase']} · ${run.notes[j['project']] ?? j['session'] ?? 'en cola'}",
      ],
    ].join('\n');
  }

  SupervisorMap _describe(DesktopSupervisor run, {bool brief = false}) => {
    'id': run.id,
    'title': run.title,
    'status': run.status,
    'started': run.started?.toIso8601String(),
    'ended': run.ended?.toIso8601String(),
    'until': run.until?.toIso8601String(),
    'active': run.active,
    if (run.canRecoverInterrupted) 'interrupted': true,
    if (run.continuation case final next?) 'continuedIn': next.id,
    'parallel': run.parallel,
    'occupied': run.occupied,
    'attention': run.attention,
    'projects': [for (final j in run.jobs) name(j['project'])],
    if (!brief) ...{
      'linked': run.linked,
      'busy': run.busy,
      'offline': run.offline,
      'paused': run.paused,
      'credits': run.autoResume,
      'recover': run.recover,
      'report': run.report,
      'autonomous': run.autonomous,
      'tokenBudget': run.tokenBudget,
      'usedTokens': run.usedTokens,
      'delivery': [for (final o in run.objectives) o.delivery],
      'jobs': [
        for (final j in run.jobs)
          {
            'project': name(j['project']),
            'phase': j['phase'],
            'session': j['session'],
            'goal': ApiText.visible(j['goal'], 300),
            'detail': ApiText.visible(run.progress(j), 350),
            if (SupervisorQueue.of(j).isNotEmpty)
              'queue': [
                for (final i in SupervisorQueue.of(j))
                  {
                    for (final k in ['key', 'title', 'state', 'pr', 'note'])
                      k: ?i[k],
                  },
              ],
            if (run.active)
              'pending': [
                for (final d
                    in run.sessionFor(j)?.pendingDecisions ??
                        const <SessionDecision>[])
                  {
                    'id': d.id,
                    'kind': d.kind.name,
                    'title': ApiText.visible(d.title, 180),
                  },
              ],
          },
      ],
    },
  };

  Future<SupervisorMap> command(Map args) async {
    final action = args['action'] ?? 'status';
    final fleet = vm._fleet;
    final all = fleet?.runs ?? [if (vm.id != null) vm];
    final id = args['id'] as String?;
    final page = (args['offset'] as int? ?? 0).clamp(0, 1000000);
    if (action == 'list' ||
        (action == 'history' && id == null) ||
        (action == 'status' &&
            id == null &&
            all.where((r) => r.active).length != 1)) {
      final list = all.where((r) => r.active == (action != 'history')).toList();
      return {
        'total': list.length,
        'linked': vm.linked,
        'capacity': fleet?.capacity,
        'used': fleet?.used,
        'runs': [
          for (final r in list.skip(page).take(20)) _describe(r, brief: true),
        ],
      };
    }
    late DesktopSupervisor run;
    if (action != 'start') {
      final matches = all.where((r) => id != null ? r.id == id : r.active);
      if (matches.length != 1) {
        throw StateError('Indica el ID exacto del supervisor. Usa list.');
      }
      run = matches.single;
      if (action == 'history') {
        return {
          ..._describe(run, brief: true),
          'total': run.events.length,
          'events': run.events.reversed.skip(page).take(25).toList(),
          'report': run.finalReport == null
              ? null
              : ApiText.visible(run.finalReport!, 1200),
        };
      }
      if (action == 'status') return _describe(run);
      if (action == 'resume' && id != null && run.canRecoverInterrupted) {
        return _describe(await run.recoverInterrupted());
      }
      if (!run.active || !run.linked || run.stopping) {
        throw StateError('Supervisor fuera de actividad.');
      }
      if (run.expired && action != 'stop' && action != 'cancel') {
        throw StateError('Horario finalizado.');
      }
    }
    switch (action) {
      case 'pause':
        await run.pauseRun();
      case 'resume':
        if (run.busy || run.overBudget) {
          throw StateError('Revisa sincronización y presupuesto.');
        }
        await run.resumeRun();
      case 'stop':
      case 'cancel':
        await run.stop();
      case 'configure':
        await run.configure(
          credits: args['credits'],
          restart: args['recover'],
          summary: args['report'],
          auto: args['autonomous'],
          budget: args['tokenBudget'],
        );
      case 'answer':
        final sid = args['session'];
        final job = run.jobs.where((j) => j['session'] == sid).singleOrNull;
        final s = job == null ? null : run.sessionFor(job);
        final decision = s?.pendingDecisions.firstOrNull;
        final answer = (args['answer'] as String? ?? '').trim();
        if (s == null ||
            job == null ||
            decision == null ||
            !run._canAct(job['project'], s.id) ||
            decision.id != args['decision'] ||
            decision.kind != SessionDecisionKind.question ||
            answer.isEmpty ||
            answer.length > 1500 ||
            run._answering.contains(decision.id)) {
          throw StateError(
            'Indica la pregunta pendiente y su respuesta. Las autorizaciones siguen la política del supervisor.',
          );
        }
        unawaited(
          run.resolve(
            job['project'],
            s,
            decision.id,
            answer,
            null,
            args['reopen'],
          ),
        );
      case 'start':
      case 'append':
        if (!vm.linked || fleet == null || !fleet.ready) {
          throw StateError('Vincula este escritorio a Keel.');
        }
        final goal = (args['goal'] as String? ?? '').trim();
        final names = List<String>.from(args['projects'] ?? []);
        if (names.isEmpty ||
            names.length > 8 ||
            goal.isEmpty ||
            utf8.encode(goal).length > 8000) {
          throw ArgumentError('Indica objetivo y 1–8 proyectos.');
        }
        final selected = <Project>[];
        final flows = <String, String>{};
        for (final n in names) {
          final matches = vm.projects
              .where((p) => p.name.toLowerCase() == n.toLowerCase())
              .toList();
          if (matches.length != 1) {
            throw StateError('Proyecto inexistente o ambiguo: $n');
          }
          final target = matches.single;
          if (flows.containsKey(target.id) || target.profileIds.isEmpty) {
            throw StateError('$n duplicado o sin equipo.');
          }
          final options = ProjectsStore.instance
              .choosableWorkflowsOf(target)
              .where((w) => target.workflowIds.contains(w.id));
          final wanted = args['workflows']?[n] ?? target.activeWorkflowId;
          final flow =
              options
                  .where((w) => w.id == wanted || w.name == wanted)
                  .firstOrNull ??
              (wanted == null && options.length == 1 ? options.single : null);
          if (flow == null) {
            throw StateError(
              '$n necesita workflow: ${options.map((w) => w.name).join(", ")}',
            );
          }
          flows[target.id] = flow.id;
          selected.add(target);
        }
        final spec = args['queue'] as Map?;
        final queue = <String, List<SupervisorMap>>{};
        final source = <String, SupervisorMap>{};
        if (spec != null) {
          for (final target in selected) {
            // Either one spec for all, or one per project name.
            final own = Map<String, dynamic>.from(
              spec['source'] != null ? spec : spec[target.name] ?? const {},
            );
            if (own.isEmpty) {
              throw ArgumentError('Falta la cola de ${target.name}.');
            }
            final work = await vm.loadQueue(target, own);
            if (work.isEmpty) continue;
            queue[target.id] = work;
            source[target.id] = own;
          }
          selected.removeWhere((p) => !queue.containsKey(p.id));
          flows.removeWhere((id, _) => !queue.containsKey(id));
          if (selected.isEmpty) {
            throw StateError('No hay tareas pendientes en esa fuente.');
          }
        }
        final now = DateTime.now();
        final end = args['until'] == null
            ? spec != null
                  ? now.add(SupervisorQueue.horizon)
                  : DateTime(
                      now.year,
                      now.month,
                      now.day + (now.hour >= 10 ? 1 : 0),
                      10,
                    )
            : DateTime.parse(args['until']).toLocal();
        if (end.difference(now).inSeconds < 2 ||
            end.difference(now) >
                (spec == null
                    ? const Duration(days: 1)
                    : SupervisorQueue.horizon)) {
          throw ArgumentError(
            'Corte fuera de ${spec == null ? 'las próximas 24 h' : 'los próximos 7 días'}.',
          );
        }
        final obj = SupervisorGoal(
          selected.map((p) => p.name).join(' + '),
          goal,
          selected.map((p) => p.id).toList(),
          const ['decisions', 'knowledge', 'sessions', 'roadmap', 'tasks'],
          false,
          {},
          workflows: flows,
          delivery: args['automerge'] == true ? 'merge' : 'pr',
          queue: queue,
          source: source,
        );
        if (action == 'append') {
          await run.append(obj);
        } else {
          run = await fleet.start(
            objectives: [obj],
            until: end,
            title: args['title'] ?? '',
            parallel: args['parallel'] ?? 2,
            autonomous: args['autonomous'] ?? true,
            tokenBudget: args['tokenBudget'] ?? 0,
            credits: args['credits'] ?? true,
            recover: args['recover'] ?? true,
            report: args['report'] ?? true,
          );
        }
      default:
        throw ArgumentError('Acción desconocida');
    }
    return _describe(run);
  }
}
