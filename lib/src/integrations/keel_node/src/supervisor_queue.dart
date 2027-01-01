part of '../keel_node.dart';

/// What a session declared about its queue task when it closed.
typedef QueueVerdict = ({String state, String detail});

/// The pending work of one project, whatever its source: GitHub issues,
/// Linear tickets, TASKS/ files or a list the person wrote. Items are plain
/// maps inside the job, so they are saved and restored with the window.
///
/// Item states: `pending`, `active`, `parked` (its session waits for a
/// person), `done`, `delivered` (work handed over, its source still open),
/// `blocked` and `failed`.
abstract final class SupervisorQueue {
  static const sources = {'github', 'linear', 'tasks', 'list'};
  static const horizon = Duration(days: 7);
  static const parkAfter = Duration(minutes: 10);
  static const maxTries = 2, maxRounds = 4, maxFailuresInRow = 3;
  static const _linear = 'https://api.linear.app/graphql';
  static const _open = {'pending', 'active', 'parked'};

  static List<SupervisorMap> of(Map job) =>
      (job['queue'] as List? ?? const []).cast<SupervisorMap>();
  static SupervisorMap? current(Map job) =>
      of(job).where((i) => i['state'] == 'active').firstOrNull;
  static bool settled(Map item) => !_open.contains(item['state']);

  static SupervisorMap item(
    String source,
    String key,
    String title, {
    String url = '',
    String body = '',
  }) => {
    'source': source,
    'key': key,
    'title': ApiText.visible(title, 180),
    'url': url,
    if (body.trim().isNotEmpty) 'body': ApiText.visible(body, 4000),
    'state': 'pending',
  };

  /// The queue a sentence asks for, or null when it describes one objective.
  /// "no toques los issues" and "issue #97" are not queues.
  static SupervisorMap? detect(String text) {
    final s = text.toLowerCase();
    const word = r'(?:is+ues|isues|tickets|tareas|tasks|pendientes)';
    final plural = RegExp(
      '\\b(?:todos|todas|los|las|cada|all|every|open|abiertos|abiertas)\\b'
      '[^.\\n]{0,40}\\b$word\\b',
    );
    final negated = RegExp(
      '\\b(?:no|sin|nunca|never|without|not)\\b[^.\\n]{0,40}\\b$word\\b',
    );
    final wanted = s
        .split(RegExp(r'[.\n;]'))
        .where((part) => !negated.hasMatch(part))
        .join('\n');
    final keys = RegExp(r'(?<![\w/])#(\d+)\b|\b([a-z]{2,6}-\d+)\b');
    final except = RegExp(
      r'\b(?:menos|excepto|salvo|except)\b([^.\n]*)',
    ).firstMatch(wanted)?.group(1);
    List<String> read(String value) => [
      for (final m in keys.allMatches(value))
        m[1] != null ? '#${m[1]}' : m[2]!.toUpperCase(),
    ];
    final all = plural.hasMatch(wanted);
    final listed = RegExp('\\b$word\\b').hasMatch(wanted)
        ? read(wanted.replaceFirst(except ?? '\u0000', ''))
        : const <String>[];
    if (!all && listed.length < 2) return null;
    final source = RegExp(r'\blinear\b').hasMatch(wanted)
        ? 'linear'
        : RegExp(r'\b(?:is+ues|isues|github)\b').hasMatch(wanted)
        ? 'github'
        : RegExp(r'\btasks/|\btareas\b').hasMatch(wanted)
        ? 'tasks'
        : null;
    if (source == null) return null;
    return {
      'source': source,
      if (!all) 'only': listed,
      if (except != null) 'exclude': read(except),
    };
  }

  /// Reads the open work of [spec] for [project]. Throws with the reason:
  /// a queue that cannot be read never starts as a single objective.
  static Future<List<SupervisorMap>> load(Project project, Map spec) async {
    final source = spec['source'];
    if (!sources.contains(source)) {
      throw ArgumentError('Fuente de cola desconocida: $source');
    }
    List<String> names(String key) => [
      for (final v in spec[key] as List? ?? const []) '$v'.trim().toUpperCase(),
    ];
    final only = names('only'), exclude = names('exclude');
    final found = switch (source) {
      'github' => await _github(project, spec),
      'list' => [
        for (final (i, v) in (spec['items'] as List? ?? const []).indexed)
          v is Map
              ? item(
                  'list',
                  '${v['key'] ?? i + 1}',
                  '${v['title'] ?? v['key'] ?? ''}',
                  url: '${v['url'] ?? ''}',
                  body: '${v['body'] ?? ''}',
                )
              : item('list', '${i + 1}', '$v', body: '$v'),
      ],
      _ => await _read(project, spec),
    };
    bool matches(List<String> keys, String key) =>
        keys.contains(key.toUpperCase()) ||
        keys.contains(key.replaceFirst('#', ''));
    return [
      for (final i in found)
        if ((only.isEmpty || matches(only, i['key'])) &&
            !matches(exclude, i['key']))
          i,
    ];
  }

  static String get _gh =>
      File('/opt/homebrew/bin/gh').existsSync() ? '/opt/homebrew/bin/gh' : 'gh';

  static Future<String> _run(Project project, List<String> args) async {
    final r = await Process.run(
      _gh,
      args,
      workingDirectory: project.workingDirectory,
      environment: {'GH_PROMPT_DISABLED': '1'},
    ).timeout(const Duration(seconds: 30));
    if (r.exitCode != 0) {
      throw StateError(ApiText.visible('gh ${args[1]}: ${r.stderr}', 200));
    }
    return r.stdout as String;
  }

  static Future<List<SupervisorMap>> _github(Project project, Map spec) async {
    final repo = '${spec['repo'] ?? ''}'.trim();
    final raw =
        jsonDecode(
              await _run(project, [
                'issue',
                'list',
                if (repo.isNotEmpty) ...['--repo', repo],
                for (final l in spec['labels'] as List? ?? const []) ...[
                  '--label',
                  '$l',
                ],
                '--state',
                'open',
                '--limit',
                '500',
                '--json',
                'number,title,url,labels',
              ]),
            )
            as List;
    // p0 first, then the oldest.
    int rank(Map i) {
      final text = [
        i['title'],
        for (final l in i['labels'] as List) l['name'],
      ].join(' ');
      final level = RegExp(
        r'\bp([0-4])\b',
        caseSensitive: false,
      ).firstMatch(text)?.group(1);
      return (int.parse(level ?? '5')) * 1000000 + (i['number'] as int);
    }

    final issues = raw.cast<Map>()..sort((a, b) => rank(a) - rank(b));
    return [
      for (final i in issues)
        item('github', '#${i['number']}', i['title'], url: i['url']),
    ];
  }

  static String get _linearKey =>
      SecretsService.instance.notifier.valuesFor([
        'LINEAR_API_KEY',
      ])['LINEAR_API_KEY'] ??
      '';

  /// Linear and TASKS/ go through the reader Automode already uses.
  static Future<List<SupervisorMap>> _read(Project project, Map spec) async {
    final linear = spec['source'] == 'linear';
    final answer = await const TicketReader().read(
      AutomodeWatcher(
        id: 'supervisor',
        source: linear ? TicketSource.linear : TicketSource.tasks,
        keelProjectId: project.id,
        linearTeam: '${spec['team'] ?? ''}',
        labels: List<String>.from(spec['labels'] ?? const []),
        states: List<String>.from(spec['states'] ?? const []),
      ),
      linearApiKey: linear ? _linearKey : '',
      projectPath: project.workingDirectory,
    );
    return answer.when(
      ok: (list) => [
        for (final f in list)
          item(
            linear ? 'linear' : 'tasks',
            f.key,
            f.title,
            url: f.url,
            body: f.body,
          ),
      ],
      err: (reason) => throw StateError(reason),
    );
  }

  /// Whether the source itself says the item is closed. Null: it has no
  /// state to ask for, or could not be reached.
  static Future<bool?> closed(Project project, Map item) async {
    try {
      switch (item['source']) {
        case 'github':
          final out = await _run(project, [
            'issue',
            'view',
            item['url'],
            '--json',
            'state',
          ]);
          return jsonDecode(out)['state'] == 'CLOSED';
        case 'linear':
          final r = await http
              .post(
                Uri.parse(_linear),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': _linearKey,
                },
                body: jsonEncode({
                  'query': r'query($id:String!){issue(id:$id){state{type}}}',
                  'variables': {'id': item['key']},
                }),
              )
              .timeout(const Duration(seconds: 20));
          final type =
              jsonDecode(r.body)['data']?['issue']?['state']?['type']
                  as String?;
          return type == null
              ? null
              : const {'completed', 'canceled'}.contains(type);
      }
    } catch (_) {
      // Unknown is not closed. The caller keeps the item open.
    }
    return null;
  }

  /// Closes a resolved item at its source. Linear is only read: its own
  /// GitHub integration moves the ticket, and the team's states are not ours.
  static Future<bool> close(Project project, Map item) async {
    switch (item['source']) {
      case 'github':
        final pr = item['pr'] as String?;
        await _run(project, [
          'issue',
          'close',
          item['url'],
          '--comment',
          pr == null
              ? 'Already resolved on the default branch. Checked by an audited review.'
              : 'Resolved by $pr.',
        ]);
        return await closed(project, item) == true;
      case 'tasks':
        final root = p.join(project.workingDirectory, 'TASKS');
        final file = File(p.normalize(p.join(root, item['key'])));
        if (!p.isWithin(root, file.path)) return false;
        final text = await file.readAsString();
        final state = RegExp(r'^estado:.*$', multiLine: true);
        if (!state.hasMatch(text)) return false;
        await file.writeAsString(
          '${text.replaceFirst(state, 'estado: hecho').trimRight()}\n\n'
          '## Entrega\n\n${item['pr'] ?? 'Ya estaba resuelta.'}\n'
          '${item['note'] ?? ''}\n',
        );
        return true;
      case 'list':
        return true;
    }
    return false;
  }

  static final _verdict = RegExp(
    r'COLA:[\s*`]*(YA_RESUELTO|RESUELTO|PARCIAL|BLOQUEADO)\b[\s*`·:—-]*([^\n]*)',
  );

  /// The last verdict the team wrote. The request itself carries the format,
  /// so messages from the person or from Keel never count.
  static QueueVerdict? verdict(Session s) {
    final texts = [
      for (final m in s.messages.reversed)
        if (m.role.name == 'assistant') m.text,
      for (final n in s.resolutionCase?.nodes.reversed ?? const <WorkNode>[])
        n.output?.summary ?? '',
    ];
    for (final text in texts) {
      final m = _verdict.allMatches(text).lastOrNull;
      if (m != null) {
        return (state: m[1]!, detail: ApiText.visible(m[2]!.trim(), 400));
      }
    }
    return null;
  }

  static const format =
      'La última línea del resumen de tu entrega es una de estas, tal cual:\n'
      'COLA: RESUELTO · todos sus criterios quedan cumplidos con este PR\n'
      'COLA: YA_RESUELTO · ya estaba en la rama principal, con la evidencia\n'
      'COLA: PARCIAL · qué falta, solo si otra sesión puede hacerlo ya en este repositorio\n'
      'COLA: BLOQUEADO · qué falta y de quién depende: otro repositorio, un proveedor, una credencial, un equipo físico o una decisión\n'
      'Si entregaste un PR y todo lo que queda depende de otros, es BLOQUEADO, no PARCIAL. Si queda algo de las dos clases, es PARCIAL y nombra solo lo que se puede hacer aquí.';

  static String prompt(SupervisorMap job, SupervisorMap item, String delivery) {
    final all = of(job);
    final key = item['key'], source = item['source'];
    final link = switch (source) {
      'github' => 'Closes ${item['url']}',
      'linear' => 'Fixes $key',
      _ => null,
    };
    return '''

COLA · tarea ${all.indexOf(item) + 1} de ${all.length} · $source
Trabaja SOLO esta tarea. El resto del objetivo es contexto: las demás tareas tienen su propia sesión.
$key · ${item['title']} ${item['url']}
${item['body'] ?? ''}
${item['note'] == null ? '' : 'Ya se trabajó antes. Continúa desde la rama principal con lo que falta: ${item['note']} ${item['pr'] ?? ''}'}
${(item['tries'] as int? ?? 0) == 0 || item['session'] == null ? '' : 'El intento anterior falló y dejó trabajo en la rama local keel/supervisor-${item['session']}. Revísalo y aprovecha lo que sirva.'}
Lee la tarea completa con sus comentarios y comprueba primero qué está ya resuelto en la rama principal.
${link == null ? '' : 'Si el PR la resuelve completa, su descripción lleva «$link». Si es parcial, solo la menciona. Esto manda sobre cualquier otra indicación de no cerrarla.'}
${delivery == 'merge' ? 'Keel comprueba que quede cerrada después del merge.' : ''}
No cierres ni crees otras tareas. Si depende de una persona, haz lo que no dependa de ella y declara el bloqueo.
$format''';
  }

  static String summary(Map job) {
    final all = of(job);
    return [
      for (final (state, label) in const [
        ('done', 'Resueltas'),
        ('delivered', 'Entregadas, falta cerrarlas'),
        ('blocked', 'Bloqueadas'),
        ('failed', 'Fallidas'),
        ('parked', 'Esperan tu respuesta'),
        ('active', 'Sin terminar'),
        ('pending', 'Sin empezar'),
      ])
        if (all.any((i) => i['state'] == state))
          '$label:\n${[for (final i in all.where((i) => i['state'] == state)) '- ${i['key']} ${i['title']}${i['pr'] == null ? '' : ' · ${i['pr']}'}${i['note'] == null ? '' : ' · ${i['note']}'}'].join('\n')}',
    ].join('\n\n');
  }
}

/// Moves a job from one task of its queue to the next. Only for local runs:
/// the API's single window has no queue.
extension SupervisorQueueRun on DesktopSupervisor {
  static bool _needsPerson(Session s) =>
      s.pendingPermission != null ||
      s.pendingDecisions.isNotEmpty ||
      s.planAwaitingDecision;

  Session? _sessionOf(String project, Object? sid) => projects
      .where((p) => p.id == project)
      .expand((p) => p.sessions)
      .where((s) => s.id == sid)
      .firstOrNull;

  /// An interrupted task first, then one whose question was answered, then
  /// the next in order.
  SupervisorMap? _pick(SupervisorMap job, {bool waiting = false}) {
    final all = SupervisorQueue.of(job);
    bool ready(SupervisorMap i) {
      final s = _sessionOf(job['project'], i['session']);
      return waiting || s == null || !_needsPerson(s);
    }

    return SupervisorQueue.current(job) ??
        all.where((i) => i['state'] == 'parked' && ready(i)).firstOrNull ??
        all.where((i) => i['state'] == 'pending').firstOrNull;
  }

  /// Takes the next task. True when it reattached a parked session, so no
  /// new one has to start.
  bool _takeNext(SupervisorMap job) {
    final project = job['project'] as String;
    final item = _pick(job) ?? _pick(job, waiting: true);
    if (item == null) return false;
    final session = item['state'] == 'parked'
        ? _sessionOf(project, item['session'])
        : null;
    item['state'] = 'active';
    item.remove('since');
    notes.remove(project);
    if (session == null) return false;
    job['session'] = session.id;
    job['phase'] = 'running';
    _owned[project] = session.id;
    return true;
  }

  void _release(SupervisorMap job) {
    final sid = job.remove('session');
    if (sid != null) {
      final past = List<String>.from(job['past'] ?? const []);
      if (!past.contains(sid)) past.add(sid);
      job['past'] = past;
    }
    _owned.remove(job['project']);
    job['phase'] = 'queued';
    _observed[job['project']] = 'queued';
  }

  /// A question for a person holds its own task, never the whole queue.
  Future<bool> _park(SupervisorMap job, Session s) async {
    final item = SupervisorQueue.current(job);
    if (item == null) return false;
    if (!_needsPerson(s)) {
      item.remove('since');
      return false;
    }
    final since = DateTime.tryParse(item['since'] ?? '');
    if (since == null) {
      item['since'] = DateTime.now().toIso8601String();
      return false;
    }
    if (DateTime.now().difference(since) < SupervisorQueue.parkAfter) {
      return false;
    }
    item
      ..['state'] = 'parked'
      ..['session'] = s.id;
    if (_pick(job) == null) {
      item['state'] = 'active';
      return false;
    }
    _record('parked', project: job['project'], detail: _name(item));
    _release(job);
    await _save();
    return true;
  }

  String _name(Map item) => '${item['key']} · ${item['title']}';

  /// Keel retries a broken step forever while the session still reads as
  /// running. After this many rounds the task yields to the next one.
  static bool stuck(Session s) {
    final round = RegExp(
      r'^Autorrecuperación de .*ronda (\d+)\.?$',
      dotAll: true,
    ).firstMatch(s.messages.lastOrNull?.text.trim() ?? '')?.group(1);
    return int.parse(round ?? '0') >= 8;
  }

  /// Settles the current task against its source and returns the job's next
  /// phase. `queued` means there is more work.
  Future<String> _settle(
    SupervisorMap job,
    Project? project,
    Session? s,
    String phase,
  ) async {
    final item = SupervisorQueue.current(job);
    if (item == null || project == null) return phase;
    final run = id, sid = job['session'];
    final note = notes[project.id];
    final url = RegExp(r'https://\S+/pull/\d+').firstMatch(note ?? '')?[0];
    if (url != null) item['pr'] = url;
    final merged = url != null && (note?.endsWith('MERGED') ?? false);
    final v = s == null ? null : SupervisorQueue.verdict(s);
    var state = 'failed';
    String? why;
    if (phase == 'finished') {
      final closed = await itemClosed(project, item);
      if (run != id || !linked || stopping || paused) return 'waiting';
      if (closed == true) {
        state = 'done';
      } else if (v == null && item['asked'] == null) {
        item['asked'] = DateTime.now().toIso8601String();
        await _save();
        askSession(
          project.id,
          s!.id,
          'Supervisor · Falta el resultado de ${item['key']}. Comprueba sus criterios contra lo entregado, sin empezar trabajo nuevo.\n${SupervisorQueue.format}',
        );
        return 'waiting';
      } else if (v == null &&
          (s!.isRunning ||
              DateTime.now()
                      .difference(DateTime.parse(item['asked']))
                      .inMinutes <
                  2)) {
        return 'waiting';
      } else {
        why = v?.detail ?? 'La sesión no confirmó si quedó resuelta.';
        final delivery = s!.supervisedDelivery;
        switch (v?.state) {
          case 'BLOQUEADO':
            state = 'blocked';
          case 'RESUELTO' when !merged:
            state = 'delivered';
            why = delivery == 'merge' ? 'Falta fusionar el PR.' : null;
          case 'YA_RESUELTO'
              when delivery != 'merge' || !SupervisorPolicy.verified(s):
            state = 'delivered';
            why = 'Según la sesión ya estaba resuelta. $why';
          case 'RESUELTO' || 'YA_RESUELTO':
            item['note'] = why;
            var ok = false;
            try {
              ok = await closeItem(project, item);
            } catch (e) {
              why = 'No se pudo cerrar: ${ApiText.visible('$e', 160)}';
            }
            if (run != id || !linked) return 'waiting';
            state = ok ? 'done' : 'delivered';
            if (!ok && item['source'] == 'linear') {
              why = 'PR fusionado. Falta mover el ticket en Linear.';
            }
          case 'PARCIAL' when !merged:
            // The next session starts from main and would repeat this PR.
            state = 'delivered';
            why = 'Parcial, falta: $why';
          default:
            final rounds = (item['rounds'] as int? ?? 0) + 1;
            item['rounds'] = rounds;
            state = rounds < SupervisorQueue.maxRounds ? 'pending' : 'blocked';
        }
      }
      job['failures'] = 0;
    } else {
      final failures = (job['failures'] as int? ?? 0) + 1;
      job['failures'] = failures;
      why = note ?? s?.messages.lastOrNull?.text ?? 'La sesión falló.';
      // A session that never opened says nothing about the task itself.
      final tries = (item['tries'] as int? ?? 0) + (s == null ? 0 : 1);
      item['tries'] = tries;
      if (tries < SupervisorQueue.maxTries) state = 'pending';
      job['after'] = DateTime.now()
          .add(Duration(minutes: failures * 5))
          .toIso8601String();
    }
    item
      ..remove('asked')
      ..remove('since')
      ..['state'] = state;
    if (why == null || state == 'done') {
      item.remove('note');
    } else {
      item['note'] = ApiText.visible(why, 400);
    }
    if (sid != null) item['session'] = sid;
    _record(
      'task_$state',
      project: project.id,
      detail: [_name(item), ?item['pr'], ?item['note']].join(' · '),
    );
    if (state == 'pending' && phase != 'finished') {
      // Give the rest a turn before trying the same failure again.
      (job['queue'] as List)
        ..remove(item)
        ..add(item);
    }
    await _save();
    if ((job['failures'] as int) >= SupervisorQueue.maxFailuresInRow) {
      notes[project.id] =
          'Tres tareas seguidas fallaron. La cola se detuvo: ${item['note']}';
      return 'failed';
    }
    if (_pick(job, waiting: true) == null) await _refill(job, project);
    if (_pick(job, waiting: true) != null) {
      _release(job);
      await _save();
      return 'queued';
    }
    notes.remove(project.id);
    return SupervisorQueue.of(job).every((i) => i['state'] == 'failed')
        ? 'failed'
        : 'finished';
  }

  /// Work that appeared, or was unlocked, while the queue was running.
  Future<void> _refill(SupervisorMap job, Project project) async {
    final spec = job['source'] as Map?;
    if (spec == null || spec['source'] == 'list' || spec['only'] != null) {
      return;
    }
    try {
      final known = {for (final i in SupervisorQueue.of(job)) i['key']};
      final fresh = [
        for (final i in await loadQueue(project, spec))
          if (!known.contains(i['key'])) i,
      ];
      if (fresh.isEmpty) return;
      (job['queue'] as List).addAll(fresh);
      _record(
        'queued',
        project: project.id,
        detail: fresh.map((i) => i['key']).join(' · '),
      );
    } catch (e) {
      _record(
        'error',
        project: project.id,
        detail: 'No se pudo releer la cola: ${ApiText.visible('$e', 160)}',
      );
    }
  }
}
