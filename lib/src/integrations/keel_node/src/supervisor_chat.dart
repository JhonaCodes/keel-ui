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
    if (groups.isEmpty)
      return direct.where((p) => p.name.contains('-')).toList();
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
      await command({
        'action': 'start',
        'goal': text,
        'projects': targets.map((p) => p.name).toList(),
        'automerge': requestsMerge(text),
        'parallel':
            RegExp(
              r'\b(una sola|una a la vez|1 sesi[oó]n|de a uno)\b',
              caseSensitive: false,
            ).hasMatch(text)
            ? 1
            : 2,
      });
      return summary();
    } catch (e) {
      return 'Supervisor · $e';
    }
  }

  String name(String id) =>
      vm.projects.where((p) => p.id == id).firstOrNull?.name ?? id;
  String summary() => [
    'Supervisor · ${vm.id ?? "—"} · máximo ${vm.parallel} · hasta ${vm.until?.toLocal()}',
    if (vm.offline) 'Sin sincronización. Estado local.',
    if (vm.objectives.any((o) => o.delivery == 'merge'))
      'Worktrees independientes · PR y automerge con verificaciones',
    for (final j in vm.jobs)
      "${name(j['project'])} · ${j['phase']} · ${vm.notes[j['project']] ?? j['session'] ?? 'en cola'}",
  ].join('\n');

  Future<SupervisorMap> command(Map args) async {
    final action = args['action'] ?? 'status';
    if (action != 'status' && (!vm.linked || vm.busy))
      throw StateError(
        vm.linked
            ? 'Sincronizando, vuelve a intentar.'
            : 'Vincula este escritorio a Keel.',
      );
    switch (action) {
      case 'status':
        break;
      case 'pause':
        await vm.pauseRun();
      case 'resume':
        await vm.resumeRun();
      case 'stop':
        await vm.stop();
      case 'configure':
        await vm.configure(
          credits: args['credits'],
          restart: args['recover'],
          summary: args['report'],
        );
      case 'start':
        if (vm.active)
          throw StateError('Ya hay una jornada activa. ${summary()}');
        final goal = (args['goal'] as String? ?? '').trim();
        final names = List<String>.from(args['projects'] ?? []);
        if (names.isEmpty ||
            names.length > 8 ||
            goal.isEmpty ||
            utf8.encode(goal).length > 8000)
          throw ArgumentError('Indica objetivo y 1–8 proyectos.');
        final selected = <Project>[];
        final flows = <String, String>{};
        for (final n in names) {
          final matches = vm.projects
              .where((p) => p.name.toLowerCase() == n.toLowerCase())
              .toList();
          if (matches.length != 1)
            throw StateError('Proyecto inexistente o ambiguo: $n');
          final target = matches.single;
          if (flows.containsKey(target.id) || target.profileIds.isEmpty)
            throw StateError('$n duplicado o sin equipo.');
          final options = ProjectsStore.instance
              .choosableWorkflowsOf(target)
              .where((w) => target.workflowIds.contains(w.id));
          final wanted = args['workflows']?[n] ?? target.activeWorkflowId;
          final flow =
              options
                  .where((w) => w.id == wanted || w.name == wanted)
                  .firstOrNull ??
              (wanted == null && options.length == 1 ? options.single : null);
          if (flow == null)
            throw StateError(
              '$n necesita workflow: ${options.map((w) => w.name).join(", ")}',
            );
          flows[target.id] = flow.id;
          selected.add(target);
        }
        final now = DateTime.now();
        final end = args['until'] == null
            ? DateTime(
                now.year,
                now.month,
                now.day + (now.hour >= 10 ? 1 : 0),
                10,
              )
            : DateTime.parse(args['until']).toLocal();
        if (end.difference(now).inSeconds < 2 ||
            end.difference(now).inSeconds > 86400)
          throw ArgumentError('Corte fuera de las próximas 24 h.');
        final obj = SupervisorGoal(
          names.join(' + '),
          goal,
          selected.map((p) => p.id).toList(),
          const ['decisions', 'knowledge', 'sessions', 'roadmap', 'tasks'],
          false,
          {},
          workflows: flows,
          delivery: args['automerge'] == true ? 'merge' : 'pr',
        );
        final old = vm.id;
        await vm.launch(end, [
          obj,
        ], (args['parallel'] as int? ?? 2).clamp(1, 2));
        if (vm.id == old || vm.id == null)
          throw StateError(
            'Inicio sin confirmar. Revisa Supervisor antes de reintentar.',
          );
      default:
        throw ArgumentError('Acción desconocida');
    }
    return {
      'id': vm.id,
      'linked': vm.linked,
      'busy': vm.busy,
      'paused': vm.paused,
      'offline': vm.offline,
      'active': vm.active,
      'parallel': vm.parallel,
      'until': vm.until?.toIso8601String(),
      'credits': vm.autoResume,
      'recover': vm.recover,
      'report': vm.report,
      'jobs': [
        for (final j in vm.jobs)
          {
            'project': name(j['project']),
            'phase': j['phase'],
            'session': j['session'],
            'detail':
                vm.notes[j['project']] ??
                vm.progress(j).split('').take(350).join(),
          },
      ],
    };
  }
}
