import 'package:flutter/material.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import '../logic_explorer/logic_explorer_screen.dart';
import 'coding_rules.dart';
import 'runtime.dart';
import 'registry.dart';

Future<void> openLogic(BuildContext context, {Project? project}) =>
    showFormPanel<void>(
      context,
      width: 1900,
      child: LogicEntry(project: project),
    );

class LogicEntry extends StatefulWidget {
  const LogicEntry({super.key, this.project, this.projects, this.service});
  final Project? project;
  final List<Project>? projects;
  final WorkspaceRuntime? service;
  @override
  State<LogicEntry> createState() => _LogicEntryState();
}

class _LogicEntryState extends State<LogicEntry> {
  late final runtime = widget.service ?? WorkspaceRuntime.instance;
  late final items = widget.projects ?? ProjectsStore.instance.data.projects;
  late Project? selected =
      widget.project ??
      (widget.projects == null
          ? ProjectsStore.instance.data.selectedProject
          : null);
  late Future<({Binding b, CodingRules rules})>? loading = selected == null
      ? null
      : read(selected!);
  bool expanded = false;
  Future<({Binding b, CodingRules rules})> read(Project p) async {
    final b = await runtime.binding(p);
    if (p.workingDirectory.trim().isEmpty ||
        !p.workingDirectory.startsWith('/') &&
            !RegExp(r'^[A-Za-z]:').hasMatch(p.workingDirectory)) {
      throw StateError('No local root');
    }
    final rules = await runtime.reader.read(p, b);
    return (b: b, rules: rules);
  }

  void select(Project? p) {
    if (p == null) return;
    if (widget.projects == null) ProjectsStore.instance.selectProject(p.id);
    setState(() {
      selected = p;
      loading = read(p);
      expanded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final es = Localizations.localeOf(context).languageCode == 'es';
    return Material(
      color: AppColors.bg,
      child: FutureBuilder(
        future: loading,
        builder: (context, snap) {
          final ready = snap.connectionState == ConnectionState.done
              ? snap.data
              : null;
          final rules = ready?.rules;
          final b = ready?.b;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    if (ready == null || !ready.b.effectiveSpace.enableMap)
                      const BackButton(),
                    const Icon(
                      Icons.account_tree_outlined,
                      color: AppColors.brass,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButton<String>(
                        value: selected?.id,
                        isExpanded: true,
                        hint: Text(es ? 'Elegí un proyecto' : 'Choose project'),
                        items: [
                          for (final p in items)
                            DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                '# ${p.name}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) =>
                            select(items.where((p) => p.id == id).firstOrNull),
                      ),
                    ),
                    if (rules != null)
                      Flexible(
                        child: TextButton.icon(
                          onPressed: () => setState(() => expanded = !expanded),
                          icon: Icon(expanded ? Icons.expand_less : Icons.rule),
                          label: Text(
                            es
                                ? 'Reglas de código · ${rules.files.length}'
                                : 'Coding rules · ${rules.files.length}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    if (selected != null)
                      IconButton(
                        onPressed: () => select(selected),
                        icon: const Icon(Icons.refresh),
                        tooltip: es ? 'Volver a leer' : 'Reload',
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (expanded && rules != null)
                Flexible(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (rules.files.isEmpty)
                        Text(
                          es
                              ? 'Sin reglas locales detectadas'
                              : 'No local rules detected',
                        ),
                      for (final entry in rules.files.entries)
                        ExpansionTile(
                          title: Text(entry.key),
                          children: [SelectableText(entry.value)],
                        ),
                      for (final name in rules.skipped) Text('⚠ $name'),
                    ],
                  ),
                ),
              Expanded(
                flex: 3,
                child: b != null && !b.effectiveSpace.enableMap
                    ? const Center(
                        child: Text('Logic Explorer disabled · Workspaces'),
                      )
                    : b != null
                    ? LogicExplorerScreen(
                        key: ValueKey(b.scope),
                        workspaceId: b.namespace,
                        projectId: b.project,
                        root: b.root,
                        projectName: selected!.name,
                      )
                    : Center(
                        child: loading != null && !snap.hasError
                            ? const CircularProgressIndicator()
                            : Text(
                                snap.hasError
                                    ? (es
                                          ? 'Proyecto no disponible'
                                          : 'Project unavailable')
                                    : (es
                                          ? 'Seleccioná un proyecto para abrir su mapa'
                                          : 'Select a project to open its map'),
                              ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
