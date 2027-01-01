part of 'supervisor_screen.dart';

class _ObjectiveForm extends StatefulWidget {
  const _ObjectiveForm({
    required this.groups,
    required this.initial,
    required this.used,
    required this.group,
  });
  final Map<String, List<Project>> groups;
  final SupervisorGoal? initial;
  final String? group;
  final Set<String> used;
  @override
  State<_ObjectiveForm> createState() => _Form();
}

class _Form extends State<_ObjectiveForm> {
  late final text = TextEditingController(text: widget.initial?.text);
  late String? selected = widget.initial?.group ?? widget.group;
  late final repos = {...?widget.initial?.repos};
  late final sources = {
    ...widget.initial?.sources ??
        ['decisions', 'knowledge', 'roadmap', 'sessions', 'tasks'],
  };
  late bool existing = widget.initial?.existing ?? false;
  bool loading = false, failed = false;
  String? reason;
  SupervisorGoal? plan;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final options = {
      'decisions': t.nightDecisions,
      'knowledge': t.nightKnowledge,
      'roadmap': t.nightRoadmap,
      'sessions': t.nightSessions,
      'tasks': t.nightTasks,
    };
    final all = widget.groups.values.expand((g) => g).toSet().toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final choices = widget.groups[selected] ?? all;
    final chosen = choices.where((p) => repos.contains(p.id)).toList();
    final current = plan;
    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(label, style: Theme.of(context).textTheme.titleMedium),
    );
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text(
          current == null ? t.nightCreate : t.nightPlan,
          style: const TextStyle(fontSize: 16, fontWeight: .w600),
        ),
        shape: const Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (current == null) ...[
                DropdownButtonFormField<String>(
                  initialValue: widget.groups.containsKey(selected)
                      ? selected
                      : '',
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.nightMacro),
                  items: [
                    DropdownMenuItem(value: '', child: Text(t.nightAll)),
                    for (final g in widget.groups.keys)
                      DropdownMenuItem(value: g, child: Text(g)),
                  ],
                  onChanged: (v) => setState(() {
                    selected = v == '' ? null : v;
                    repos.clear();
                  }),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: text,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 1900,
                  decoration: InputDecoration(
                    labelText: t.nightAsk,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                heading(t.nightRepos),
                Text(t.nightMax, style: Theme.of(context).textTheme.bodySmall),
                Wrap(
                  children: [
                    for (final p in choices)
                      SizedBox(
                        width: 310,
                        child: CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(p.name),
                          value: repos.contains(p.id),
                          onChanged:
                              widget.used.contains(p.id) ||
                                  (!repos.contains(p.id) &&
                                      widget.used.length + repos.length >= 8)
                              ? null
                              : (v) => setState(() {
                                  if (v == true) {
                                    repos.add(p.id);
                                  } else {
                                    repos.remove(p.id);
                                  }
                                }),
                        ),
                      ),
                  ],
                ),
                heading(t.nightContext),
                Wrap(
                  children: [
                    for (final item in options.entries)
                      SizedBox(
                        width: 310,
                        child: CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(item.value),
                          value: sources.contains(item.key),
                          onChanged: existing && item.key == 'tasks'
                              ? null
                              : (v) => setState(() {
                                  if (v == true) {
                                    sources.add(item.key);
                                  } else {
                                    sources.remove(item.key);
                                  }
                                }),
                        ),
                      ),
                  ],
                ),
                heading(t.nightMode),
                RadioGroup<bool>(
                  groupValue: existing,
                  onChanged: (v) => setState(() {
                    existing = v ?? false;
                    if (existing) sources.add('tasks');
                  }),
                  child: Column(
                    children: [
                      RadioListTile<bool>(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.nightFull),
                        value: false,
                      ),
                      RadioListTile<bool>(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.nightExisting),
                        value: true,
                      ),
                    ],
                  ),
                ),
                if (failed)
                  Text(
                    reason ?? t.nightError,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ] else ...[
                Text(current.text),
                for (final p in chosen.where(
                  (p) => current.repos.contains(p.id),
                )) ...[
                  heading(p.name),
                  if (current.queue[p.id] case final queue?) _QueueList(queue),
                  Text(t.nightReview),
                  Text(
                    t.nightSources,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  SelectableText(
                    current.steps[p.id]!.isEmpty
                        ? t.nightNoInputs
                        : current.steps[p.id]!.join('\n'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          children: [
            TextButton(
              onPressed: loading
                  ? null
                  : () {
                      if (current == null) {
                        Navigator.pop(context);
                      } else {
                        setState(() => plan = null);
                      }
                    },
              child: Text(current == null ? t.buttonCancel : t.nightBack),
            ),
            FilledButton(
              onPressed: loading || chosen.isEmpty || text.text.trim().isEmpty
                  ? null
                  : () async {
                      if (current != null) {
                        Navigator.pop(context, current);
                        return;
                      }
                      setState(() {
                        loading = true;
                        failed = false;
                      });
                      try {
                        final group =
                            selected ??
                            (chosen.length == 1
                                ? chosen.first.name
                                : chosen.map((p) => p.name).join(' + '));
                        final result = await SupervisorGoal.analyze(
                          group,
                          text.text,
                          chosen,
                          sources.toList(),
                          existing,
                        );
                        if (mounted) setState(() => plan = result);
                      } catch (e) {
                        if (mounted) {
                          setState(() {
                            failed = true;
                            reason = e is StateError ? e.message : null;
                          });
                        }
                      } finally {
                        if (mounted) setState(() => loading = false);
                      }
                    },
              child: Text(current == null ? t.nightAnalyze : t.nightSave),
            ),
          ],
        ),
      ),
    );
  }
}
