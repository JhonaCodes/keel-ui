import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import '../logic_explorer/logic_explorer_screen.dart';
import 'registry.dart';
import 'logic_entry.dart';
import 'coding_rules.dart';
import 'runtime.dart';
import 'tools/workspace_tools.dart';

Future<void> openWorkspaces(BuildContext context) =>
    showFormPanel<void>(context, width: 1150, child: const WorkspacesScreen());

class WorkspacesScreen extends StatefulWidget {
  const WorkspacesScreen({super.key, this.projects, this.runtime});
  final List<Project>? projects;
  final WorkspaceRuntime? runtime;
  @override
  State<WorkspacesScreen> createState() => _Panel();
}

class _Panel extends State<WorkspacesScreen> {
  late final service = widget.runtime ?? WorkspaceRuntime.instance;
  Registry get store => service.registry;
  List<Project> get projects =>
      widget.projects ?? ProjectsStore.instance.data.projects;
  List<Space> spaces = [];
  Project? project;
  Space? space;
  Binding? binding;
  Json? source;
  List<Json> sessions = [];
  WorkspaceTools? tools;
  String? selected;
  String search = '', output = '', notice = '';
  bool busy = false, creating = false, network = false;
  int generation = 0, tab = 0;
  CodingRules? local;
  bool enableTools = true, enableMap = true;
  List<Json> samples = [];
  final fields = List.generate(8, (_) => TextEditingController());
  bool get es => Localizations.localeOf(context).languageCode == 'es';
  String t(String a, String b) => es ? a : b;
  bool get active => binding?.space?.id == space?.id && space != null;
  @override
  void initState() {
    super.initState();
    project = widget.projects != null
        ? projects.firstOrNull
        : ProjectsStore.instance.data.selectedProject ?? projects.firstOrNull;
    unawaited(load());
  }

  @override
  void dispose() {
    for (final c in fields) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load({String? view, bool sync = false}) async {
    final g = ++generation;
    setState(() {
      busy = true;
      notice = '';
      selected = null;
      output = '';
      creating = false;
    });
    try {
      final all = await store.spaces();
      final p = project;
      final b = p == null ? null : await service.binding(p);
      final localRules = b != null && p != null
          ? await service.reader.read(p, b)
          : null;
      final measured = b == null
          ? <Json>[]
          : await service.db.getAllWithPrefix('space_measure_${b.namespace}_');
      final s = view == null
          ? b?.space
          : all.where((v) => v.id == view).firstOrNull;
      final data = s?.nui == true
          ? (sync
                ? await store.sync(s!, force: true)
                : await service.db.get(store.cacheKey(s!)))
          : null;
      final engine = b != null && s != null && b.space?.id == s.id
          ? await service.catalog(b)
          : null;
      final rows =
          (await service.db.getAllWithPrefix('space_session_'))
              .where((r) => r['space'] == s?.id && r['project'] == p?.id)
              .toList()
            ..sort((a, b) => '${b['prepared']}'.compareTo('${a['prepared']}'));
      if (!mounted || g != generation) return;
      samples = measured;
      local = localRules;
      spaces = all;
      binding = b;
      space = s;
      source = data;
      tools = engine;
      sessions = rows;
      fill(s);
      if (s == null) tab = 1;
    } catch (_) {
      if (mounted && g == generation) {
        notice = t('No se pudo cargar el espacio', 'Workspace unavailable');
      }
    } finally {
      if (mounted && g == generation) setState(() => busy = false);
    }
  }

  void fill(Space? s) {
    final values = [
      s?.name ?? '',
      s?.owner ?? '',
      s?.source ?? '',
      s?.rules ?? '',
      s?.providers ?? '',
      s?.knowledge ?? '',
      '{}',
      s?.grants ?? '',
    ];
    for (var i = 0; i < values.length; i++) {
      fields[i].text = values[i];
    }
    network = s?.network ?? false;
    enableTools = s?.enableTools ?? true;
    enableMap = s?.enableMap ?? true;
  }

  Future<void> save() async {
    String v(int i) => fields[i].text.trim();
    final s = Space(
      creating ? 'ws_${DateTime.now().microsecondsSinceEpoch}' : space!.id,
      v(0),
      owner: v(1).toLowerCase(),
      source: v(2),
      rules: v(3),
      providers: v(4),
      network: network,
      knowledge: v(5),
      grants: v(7),
      enableMap: enableMap,
      enableTools: enableTools,
    );
    try {
      await store.save(s);
      if (mounted) await load(view: s.id);
    } catch (_) {
      if (mounted) {
        setState(
          () => notice = t(
            'Revisá el nombre y la organización de GitHub',
            'Check name and GitHub owner',
          ),
        );
      }
    }
  }

  Future<void> assign(String? id) async {
    final b = binding!;
    await store.assign(b, id);
    if (mounted) {
      tab = 0;
      await load();
    }
  }

  Future<void> explorer({bool demo = false}) async {
    final p = project;
    if (!demo) {
      if (p == null || !active || !space!.enableMap) return;
      final latest = await service.binding(p);
      if (!mounted) return;
      if (latest.scope != binding?.scope) {
        await load();
        return;
      }
    }
    if (!mounted) return;
    if (!demo) {
      await openLogic(context, project: p);
      return;
    }
    await showFormPanel<void>(
      context,
      width: 1800,
      child: LogicExplorerScreen(
        workspaceId: demo ? 'demo' : space!.id,
        projectId: demo ? 'sample' : p!.id,
        root: demo ? '' : binding!.root,
        projectName: demo ? 'Demo' : p!.name,
        example: demo,
      ),
    );
  }

  Widget field(int i, String label, {int lines = 1, bool enabled = true}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextField(
          controller: fields[i],
          enabled: enabled,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 10,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );
  Widget box(String title, List<Widget> content) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.rule),
    ),
    child: Material(
      color: AppColors.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          ...content,
        ],
      ),
    ),
  );
  Widget info(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SelectableText(
      text,
      style: const TextStyle(
        color: AppColors.inkSoft,
        fontSize: 13,
        height: 1.5,
      ),
    ),
  );
  Widget actions(List<Widget> children) => Wrap(
    spacing: 10,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );
  Widget nav() => ListView(
    padding: const EdgeInsets.all(10),
    children: [
      for (final s in spaces)
        ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          selectedTileColor: AppColors.brass.withValues(alpha: .12),
          selected: s.id == space?.id && !creating,
          leading: Icon(
            binding?.space?.id == s.id
                ? Icons.check_circle_outline
                : Icons.workspaces_outline,
            size: 18,
          ),
          title: Text(s.name),
          subtitle: s.owner.isEmpty
              ? null
              : Text('@${s.owner}', overflow: TextOverflow.ellipsis),
          onTap: () {
            tab = 0;
            load(view: s.id);
          },
        ),
      TextButton.icon(
        onPressed: () => setState(() {
          fill(null);
          creating = true;
          tab = 4;
        }),
        icon: const Icon(Icons.add),
        label: Text(t('Nuevo espacio', 'New workspace')),
      ),
    ],
  );
  Widget editor() => box(
    creating
        ? t('Nuevo espacio', 'New workspace')
        : t('Configuración', 'Configuration'),
    [
      field(0, t('Nombre', 'Name')),
      field(
        1,
        t('Organización GitHub · opcional', 'GitHub owner · optional'),
        enabled: creating || space?.nui != true,
      ),
      if (!creating && space?.nui == true)
        field(2, t('Clon local de nui-workspace', 'Local nui-workspace clone')),
      field(3, t('Reglas adicionales', 'Additional rules'), lines: 3),
      field(
        5,
        t('Referencias de conocimiento', 'Knowledge references'),
        lines: 2,
      ),
      field(
        4,
        t(
          'Proveedores separados por coma · vacío permite todos',
          'Provider aliases · blank allows all',
        ),
      ),
      field(
        7,
        t(
          'Nombres de secretos permitidos · separados por coma',
          'Allowed vault names · comma separated',
        ),
      ),
      info(
        t(
          'Solo referencias del almacén de Keel. No pegues claves.',
          'Use Keel vault names only. Never paste credentials.',
        ),
      ),
      SwitchListTile(
        title: const Text('Logic Explorer'),
        value: enableMap,
        onChanged: (v) => setState(() => enableMap = v),
      ),
      SwitchListTile(
        title: Text(t('Catálogo del espacio', 'Workspace tools')),
        value: enableTools,
        onChanged: (v) => setState(() => enableTools = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t('Lectura de PR en GitHub', 'GitHub PR lookups')),
        value: network,
        onChanged: (v) => setState(() => network = v),
      ),
      info(
        t(
          'Las operaciones locales se ejecutan automáticamente. Las herramientas del equipo que amplían permisos necesitan un adaptador autorizado.',
          'Local actions run automatically. Expanded team permissions require an approved adapter.',
        ),
      ),
      actions([
        FilledButton(onPressed: save, child: Text(t('Guardar', 'Save'))),
        TextButton(
          onPressed: () => load(view: space?.id),
          child: Text(t('Cancelar', 'Cancel')),
        ),
      ]),
    ],
  );
  Widget summary() => box(space!.name, [
    info(
      active
          ? '${binding!.repo ?? binding!.root}  ·  ${binding!.manual ? 'Manual' : t('Automático', 'Automatic')}'
          : t(
              'El proyecto seleccionado pertenece a otro espacio o está sin asignar.',
              'Selected project belongs elsewhere or is unassigned.',
            ),
    ),
    if (space!.nui)
      info(
        source?['revision'] == null
            ? t('Sin copia verificada', 'No verified copy')
            : '${source!['online'] == true ? t('Verificado', 'Verified') : t('Copia local', 'Offline copy')} · ${source!['date']}',
      ),
    if (active)
      info(
        '${tools?.catalog.length ?? 0} ${t('herramientas', 'tools')}   ·   ${sessions.length} ${t('sesiones', 'sessions')}',
      ),
    actions([
      FilledButton.icon(
        onPressed: active && enableMap ? () => explorer() : null,
        icon: const Icon(Icons.account_tree_outlined),
        label: const Text('Logic Explorer'),
      ),
      TextButton(
        onPressed: () => explorer(demo: true),
        child: Text(t('Probar con una compra', 'Try a purchase example')),
      ),
      if (space!.nui)
        OutlinedButton(
          onPressed: () => load(view: space!.id, sync: true),
          child: Text(t('Sincronizar', 'Sync')),
        ),
    ]),
  ]);
  Widget localFiles() => ExpansionTile(
    title: Text(t('Reglas de código', 'Coding rules')),
    subtitle: Text('${local?.files.length ?? 0} · #${project?.name ?? "—"}'),
    children: [
      for (final item
          in local?.files.entries ?? const <MapEntry<String, String>>[])
        ExpansionTile(
          title: Text(item.key),
          children: [SelectableText(item.value)],
        ),
      for (final item in local?.skipped ?? const <String>[]) Text('⚠ $item'),
    ],
  );
  Widget repos() => box(t('Asignación del proyecto', 'Project assignment'), [
    info(
      binding?.root ?? t('Agregá un proyecto en Keel', 'Add a project to Keel'),
    ),
    info(
      binding?.repo ??
          t('Origen de GitHub sin verificar', 'Unverified GitHub origin'),
    ),
    if (local != null) localFiles(),
    if (space == null) ...[
      info(
        t(
          'Elegí un espacio de la lista para asignar este proyecto.',
          'Choose a workspace from the list to assign this project.',
        ),
      ),
      TextButton.icon(
        onPressed: () => explorer(demo: true),
        icon: const Icon(Icons.account_tree_outlined),
        label: Text(
          t(
            'Logic Explorer · Probar una compra',
            'Logic Explorer · Try a purchase',
          ),
        ),
      ),
    ],
    if (binding != null) ...[
      info(
        '${binding?.space?.name ?? t('Sin asignar', 'Unassigned')} · ${binding!.manual ? 'Manual' : t('Detección automática', 'Automatic detection')}',
      ),
      actions([
        if (space != null)
          FilledButton(
            onPressed: () => assign(space!.id),
            child: Text(
              t('Asignar a ${space!.name}', 'Assign to ${space!.name}'),
            ),
          ),
        TextButton(
          onPressed: () => assign(null),
          child: Text(t('Detectar de nuevo', 'Restore detection')),
        ),
        TextButton(
          onPressed: () => assign(''),
          child: Text(t('Desvincular', 'Unassign')),
        ),
      ]),
    ],
  ]);
  Widget rules() {
    final old = source?['previous'] as String?;
    final current = source?['AGENTS.base.md'] as String? ?? '';
    return box(t('Fuentes y versiones', 'Sources and versions'), [
      if (active) localFiles(),
      if (space!.nui) ...[
        info(
          'nuimarkets/nui-workspace · master\n${source?['revision'] ?? '—'}\n${source?['date'] ?? '—'}',
        ),
        if (source?['online'] == false)
          info(
            t(
              'Sin conexión · reintento automático. Publicación pendiente.',
              'Offline · automatic retries. Publishing pending.',
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => load(view: space!.id, sync: true),
          icon: const Icon(Icons.sync),
          label: Text(t('Verificar ahora', 'Verify now')),
        ),
        for (final file in ['AGENTS.base.md', 'docs/INDEX.md'])
          ExpansionTile(
            title: Text(file),
            subtitle: Text('${source?['hash_$file'] ?? '—'}'),
            children: [SelectableText(source?[file] ?? '—')],
          ),
        if (old != null)
          ExpansionTile(
            title: Text(t('Cambios de líneas', 'Changed lines')),
            children: [
              SelectableText(
                [
                  ...old
                      .split('\n')
                      .toSet()
                      .difference(current.split('\n').toSet())
                      .map((v) => '− $v'),
                  ...current
                      .split('\n')
                      .toSet()
                      .difference(old.split('\n').toSet())
                      .map((v) => '+ $v'),
                ].join('\n'),
              ),
            ],
          ),
      ],
      info(
        space!.rules.isEmpty
            ? t('Sin reglas adicionales', 'No additional rules')
            : space!.rules,
      ),
      info(space!.knowledge),
    ]);
  }

  Future<void> run(String id) async {
    final g = generation;
    final p = project!;
    setState(() => busy = true);
    try {
      final b = await service.binding(p);
      if (b.scope != binding?.scope) throw const FormatException();
      final result = await service.execute(b, {
        'action': 'run',
        'id': id,
        'inputs': fields[6].text,
      });
      if (!mounted || g != generation) return;
      output = const JsonEncoder.withIndent('  ').convert(result);
      final next = await service.catalog(b);
      if (mounted && g == generation) tools = next;
    } catch (_) {
      if (mounted && g == generation) {
        output = t(
          'Revisá los parámetros y la asignación',
          'Check inputs and assignment',
        );
      }
    } finally {
      if (mounted && g == generation) setState(() => busy = false);
    }
  }

  Future<void> official(WorkspaceTool choice, String action) async {
    if (busy || project == null) return;
    final g = generation;
    setState(() => busy = true);
    try {
      final b = await service.binding(project!);
      if (b.scope != binding?.scope || !b.effectiveSpace.nui) {
        throw StateError('scope');
      }
      final data = await store.sync(b.effectiveSpace, force: true);
      final engine = await service.catalog(b);
      final id = choice.id;
      if (engine.describe(id)?['version'] != choice.version ||
          data?['revision'] != source?['revision']) {
        throw StateError('revision');
      }
      if (!mounted || generation != g) return;
      final result = switch (action) {
        'grant' => {'approved': await engine.approveTeam(id)},
        'revoke' => {'revoked': await engine.revokeTeam(id)},
        _ => await engine.runOfficial(
          id,
          digest('${b.namespace}/$id/${choice.version}/${data?['revision']}'),
        ),
      };
      if (mounted && g == generation) {
        tools = engine;
        output = const JsonEncoder.withIndent('  ').convert(result);
      }
    } catch (_) {
      if (mounted && g == generation) {
        output = t(
          'Revisá la versión y volvé a sincronizar',
          'Review revision and sync again',
        );
      }
    } finally {
      if (mounted && g == generation) setState(() => busy = false);
    }
  }

  Widget catalog() {
    final engine = tools!;
    final choice = engine.catalog.where((v) => v.id == selected).firstOrNull;
    return Column(
      children: [
        box(t('Herramientas disponibles', 'Available tools'), [
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: t(
                'Buscar · hasta tres sugerencias',
                'Search · up to three suggestions',
              ),
            ),
            onChanged: (v) => setState(() => search = v),
          ),
          for (final tool
              in search.isEmpty ? engine.catalog : engine.search(search))
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: tool == choice,
              leading: Icon(
                tool.risk == 'write' ? Icons.lock_outline : Icons.terminal,
              ),
              title: Text(tool.id),
              subtitle: Text('${tool.origin} · ${tool.description}'),
              onTap: () => setState(() {
                selected = tool.id;
                output = '';
                fields[6].text = jsonEncode(
                  tool.id == 'catalog.compose'
                      ? {
                          'steps': ['lines', 'trim', 'distinct', 'count'],
                          'text': 'A\nB\nA',
                        }
                      : tool.id == 'catalog.generate'
                      ? {'kind': 'tests.summary'}
                      : {
                          for (final e in tool.parameters.entries)
                            e.key: e.value == 'pr_number' ? 1 : '',
                        },
                );
              }),
            ),
        ]),
        if (choice != null)
          box(choice.id, [
            info(
              '${choice.effect}\n${choice.version} · ${choice.risk}\n${choice.parameters}',
            ),
            if (engine.teamPolicy(choice.id) case final policy?) ...[
              info(
                '${policy['effects']} · Δ ${policy['added']}\n${policy['reason']}\n${policy['limits']}\n${policy['requestedNames'] ?? ''}',
              ),
              actions([
                if (policy['approved'] == true) ...[
                  FilledButton(
                    onPressed: () => official(choice, 'run'),
                    child: Text(t('Ejecutar oficial', 'Run official')),
                  ),
                  TextButton(
                    onPressed: () => official(choice, 'revoke'),
                    child: Text(t('Revocar', 'Revoke')),
                  ),
                ] else if (policy['trusted'] == true &&
                    policy['grantable'] == true)
                  OutlinedButton(
                    onPressed: () => official(choice, 'grant'),
                    child: Text(
                      t('Autorizar estos efectos', 'Approve these effects'),
                    ),
                  ),
              ]),
            ],
            if (choice.id.startsWith('pipeline.'))
              TextButton(
                onPressed: () async {
                  await engine.removeComposition(choice.id);
                  if (mounted) await load();
                },
                child: Text(t('Retirar del catálogo', 'Remove from catalog')),
              ),
            if (choice.parameters.isNotEmpty && choice.risk != 'write')
              field(6, 'JSON', lines: 3),
            if (choice.risk != 'write')
              FilledButton.icon(
                onPressed: () => run(choice.id),
                icon: const Icon(Icons.play_arrow),
                label: Text(t('Ejecutar', 'Run')),
              ),
            if (output.isNotEmpty) SelectableText(output),
          ]),
      ],
    );
  }

  Widget body() {
    if (creating) return editor();
    if (tab == 1 || space == null) return repos();
    if (tab == 4) return editor();
    if (tab == 2) return rules();
    if (tab == 0) return Column(children: [summary(), repos()]);
    if (tools == null) return repos();
    if (tab == 3) return catalog();
    if (tab == 5) {
      return box(t('Evidencia por sesión', 'Session evidence'), [
        if (sessions.isEmpty)
          info(
            t(
              'Todavía no hay sesiones registradas',
              'No sessions recorded yet',
            ),
          ),
        for (final row in sessions)
          ExpansionTile(
            title: Text("${row['provider']} · ${row['prepared']}"),
            subtitle: Text(
              row['read'] == null
                  ? t('Lectura sin verificar', 'Read unverified')
                  : t('Lectura por MCP', 'Read via MCP'),
            ),
            children: [
              SelectableText(const JsonEncoder.withIndent('  ').convert(row)),
            ],
          ),
        if (sessions.isNotEmpty)
          TextButton.icon(
            icon: const Icon(Icons.copy),
            label: Text(t('Copiar informe', 'Copy report')),
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: jsonEncode(sessions))),
          ),
      ]);
    }
    return box(t('Consumo del proyecto', 'Project usage'), [
      for (final sample in samples.take(30))
        ExpansionTile(
          title: Text(
            '${sample['model']} · ${sample['reported'] == true ? sample['total'] : "—"} tokens',
          ),
          subtitle: Text('${sample['time']} · ${sample['ms']} ms'),
          children: [
            SelectableText(const JsonEncoder.withIndent('  ').convert(sample)),
          ],
        ),
      for (final run in tools!.evidence.reversed)
        ExpansionTile(
          title: Text('${run['tool'] ?? run['id'] ?? 'Tool'}'),
          children: [
            SelectableText(const JsonEncoder.withIndent('  ').convert(run)),
          ],
        ),
      for (final e in tools!.metrics.entries)
        info('${e.key}     ${e.value ?? '—'}'),
      info(
        t(
          'Se comparan turnos con igual tarea, revisión, modelo y caché. Sin referencia, el ahorro queda sin estimar.',
          'Comparisons require matching task, revision, model and cache. No baseline means no savings estimate.',
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final labels = es
        ? [
            'Resumen',
            'Repositorios',
            'Reglas y docs',
            'Herramientas',
            'Permisos',
            'Sesiones',
            'Consumo',
          ]
        : [
            'Overview',
            'Repositories',
            'Rules & docs',
            'Tools',
            'Permissions',
            'Sessions',
            'Usage',
          ];
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Workspaces'),
        leading: const BackButton(),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: busy ? null : () => load(),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 780;
          return Row(
            children: [
              if (!compact) ...[
                SizedBox(width: 225, child: nav()),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: Column(
                  children: [
                    if (compact) SizedBox(height: 128, child: nav()),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButton<Project>(
                              value: project,
                              isExpanded: true,
                              hint: Text(t('Proyecto', 'Project')),
                              items: [
                                for (final p in projects)
                                  DropdownMenuItem(
                                    value: p,
                                    child: Text(
                                      '# ${p.name}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (v) {
                                project = v;
                                if (v != null && widget.projects == null) {
                                  ProjectsStore.instance.selectProject(v.id);
                                }
                                tab = 0;
                                load();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              binding?.space?.name ??
                                  t('Sin asignar', 'Unassigned'),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.brass),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!creating)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (int i = 0; i < labels.length; i++)
                              TextButton(
                                onPressed: space == null && i != 1
                                    ? null
                                    : () => setState(() => tab = i),
                                style: TextButton.styleFrom(
                                  foregroundColor: i == tab
                                      ? AppColors.brass
                                      : AppColors.inkSoft,
                                ),
                                child: Text(labels[i]),
                              ),
                          ],
                        ),
                      ),
                    if (busy)
                      const LinearProgressIndicator()
                    else
                      const Divider(height: 1),
                    if (notice.isNotEmpty) Text(notice),
                    Expanded(
                      child: busy
                          ? const Center(child: CircularProgressIndicator())
                          : ListView(
                              key: ValueKey('$tab-${space?.id}'),
                              padding: const EdgeInsets.all(20),
                              children: [body()],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
