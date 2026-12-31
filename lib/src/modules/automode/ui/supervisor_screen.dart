import 'dart:async';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/plan_usage_block.dart';
import 'package:keel_ui/src/modules/machine/ui/screen/machine_screen.dart';

import 'package:flutter/material.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';
import 'package:keel_ui/src/modules/automode/ui/supervisor_panel.dart';

part 'supervisor_objective.dart';
part 'supervisor_board.dart';
part 'supervisor_detail.dart';

Future<void> openSupervisor(BuildContext context, {SupervisorFleet? fleet}) =>
    showFormPanel<void>(
      context,
      width: 1100,
      child: SupervisorScreen(fleet: fleet),
    );

class _RunEditor extends StatefulWidget {
  const _RunEditor({
    super.key,
    required this.fleet,
    required this.run,
    required this.close,
    required this.started,
  });
  final SupervisorFleet fleet;
  final DesktopSupervisor? run;
  final VoidCallback close;
  final ValueChanged<DesktopSupervisor> started;
  @override
  State<_RunEditor> createState() => _Screen();
}

class _Screen extends State<_RunEditor> {
  DesktopSupervisor get vm => widget.run ?? widget.fleet.legacy;
  bool get creating => widget.run == null;
  final name = TextEditingController();
  final workflows = <String, String>{};
  String delivery = 'local';
  bool autonomous = true, creditsEnabled = true, restart = true, summary = true;
  bool launching = false, untilDone = true;
  String? error;
  Future<void> _recover() async {
    if (launching) return;
    setState(() {
      launching = true;
      error = null;
    });
    try {
      final run = await vm.recoverInterrupted();
      if (mounted) widget.started(run);
    } catch (_) {
      if (mounted) setState(() => error = t.fleetResumeError);
    } finally {
      if (mounted) setState(() => launching = false);
    }
  }

  int budget = 0;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  final drafts = <SupervisorGoal>[];
  int limit = 2;
  TimeOfDay time = const TimeOfDay(hour: 10, minute: 0);
  bool loading = true;
  AppLocalizations get t => AppLocalizations.of(context);
  @override
  void initState() {
    super.initState();
    if (creating) unawaited(load());
  }

  Future<void> load() async {
    final data = await KeelStore.instance?.get('supervisor_drafts_v1');
    if (!mounted) return;
    if (data != null) {
      drafts.addAll([
        for (final o in data['goals'] ?? []) SupervisorGoal.read(o),
      ]);
      limit = (data['limit'] as int? ?? 2).clamp(1, 2);
      name.text = data['name'] ?? '';
      budget = data['budget'] ?? 0;
      autonomous = data['auto'] ?? true;
      workflows.addAll(Map<String, String>.from(data['workflows'] ?? {}));
      time = TimeOfDay(hour: data['hour'] ?? 10, minute: data['minute'] ?? 0);
    }
    setState(() => loading = false);
  }

  Future<void> save() async {
    await KeelStore.instance?.put('supervisor_drafts_v1', {
      'goals': [for (final o in drafts) o.toJson()],
      'limit': limit,
      'name': name.text,
      'auto': autonomous,
      'budget': budget,
      'workflows': workflows,
      'hour': time.hour,
      'minute': time.minute,
    });
  }

  Map<String, List<Project>> get groups {
    final result = <String, List<Project>>{};
    final projects = vm.projects;
    for (final g in vm.groups) {
      final members = projects
          .where((p) => g.memberIds.contains(p.id))
          .toList();
      if (members.isNotEmpty) result[g.name] = members;
    }
    for (final p in projects) {
      if (result.values.any((list) => list.contains(p))) continue;
      final key = p.name.split('-').first;
      final group =
          result.keys
              .where((n) => n.toLowerCase() == key.toLowerCase())
              .firstOrNull ??
          key;
      (result[group] ??= []).add(p);
    }
    return result;
  }

  Future<void> edit({SupervisorGoal? goal, String? group}) async {
    final taken = {
      for (final d in drafts)
        if (d != goal) ...d.repos,
    };
    final o = await showFormPanel<SupervisorGoal>(
      context,
      width: 760,
      child: _ObjectiveForm(
        groups: groups,
        initial: goal,
        group: group,
        used: taken,
      ),
    );
    if (!mounted || o == null) return;
    setState(() {
      if (goal != null) {
        drafts.remove(goal);
      }
      drafts.add(o);
    });
    await save();
  }

  String stamp(DateTime d) =>
      '${MaterialLocalizations.of(context).formatShortDate(d)} · ${TimeOfDay.fromDateTime(d).format(context)}';
  Widget metric(String name, String value, {Widget? editor}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ?editor,
          ],
        ),
      ],
    ),
  );

  Widget overview() {
    final end = nextSupervisorCutoff(DateTime.now(), time);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 18,
      runSpacing: 8,
      children: [
        metric(t.nightFrom, t.nightNow),
        metric(
          t.nightEnd,
          MaterialLocalizations.of(context).formatShortDate(end),
          editor: SupervisorTime(
            value: time,
            onChanged: (v) {
              setState(() => time = v);
              unawaited(save());
            },
          ),
        ),
        metric(
          t.nightLimit,
          '',
          editor: DropdownButton<int>(
            isDense: true,
            value: limit,
            items: const [
              DropdownMenuItem(value: 1, child: Text('1')),
              DropdownMenuItem(value: 2, child: Text('2')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => limit = v);
                unawaited(save());
              }
            },
          ),
        ),
      ],
    );
  }

  String phase(String value) => switch (value) {
    'queued' => t.supervisorQueued,
    'starting' => t.supervisorStarting,
    'running' => t.supervisorRunning,
    'waiting' => t.supervisorWaiting,
    'credits' => t.supervisorCredits,
    'finished' => t.supervisorFinished,
    'stopped' => t.supervisorStopped,
    _ => t.supervisorFailed,
  };

  Widget objective(SupervisorGoal o, {required bool live}) {
    final jobs = live
        ? vm.jobs.where((j) => o.repos.contains(j['project'])).toList()
        : <SupervisorMap>[];
    final names = {for (final p in vm.projects) p.id: p.name};
    final plan = jobs
        .expand((j) => vm.sessionFor(j)?.plan ?? const [])
        .where((item) => !item.discarded)
        .toList();
    final queue = jobs.expand(SupervisorQueue.of).toList();
    final total = queue.isNotEmpty
        ? queue.length
        : plan.isEmpty
        ? jobs.length
        : plan.length;
    final done = queue.isNotEmpty
        ? queue.where(SupervisorQueue.settled).length
        : plan.isEmpty
        ? jobs.where((j) => j['phase'] == 'finished').length
        : plan.where((i) => i.done).length;
    final ratio = total == 0 ? 0.0 : done / total;
    final color = Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.folder_outlined, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    o.group,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!live) ...[
                  IconButton(
                    tooltip: t.nightEdit,
                    onPressed: () => edit(goal: o),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: t.supervisorRemove,
                    onPressed: () {
                      setState(() => drafts.remove(o));
                      unawaited(save());
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ],
            ),
            Text(o.text, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            if (live)
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('$done/$total · ${(ratio * 100).round()}%'),
                ],
              ),
            if (!live)
              Wrap(
                spacing: 8,
                children: [
                  for (final id in o.repos) Chip(label: Text(names[id] ?? id)),
                ],
              ),
            for (final job in jobs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  job['phase'] == 'credits'
                      ? Icons.hourglass_top
                      : job['phase'] == 'finished'
                      ? Icons.check_circle_outline
                      : Icons.terminal,
                ),
                title: Text(names[job['project']] ?? job['project']),
                subtitle: Text(
                  vm.progress(job),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  vm.paused && !DesktopSupervisor.terminal(job['phase'])
                      ? t.nightPaused
                      : phase(job['phase']),
                ),
                onTap: vm.sessionFor(job) == null
                    ? null
                    : () {
                        ProjectsStore.instance.selectProject(job['project']);
                        ProjectsStore.instance.selectSession(
                          job['project'],
                          job['session'],
                        );
                        Navigator.pop(context);
                      },
              ),
            if (queue.isNotEmpty) _QueueList(queue),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(t.nightDetails),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SelectableText(o.text),
                ),
                for (final id in o.repos)
                  ListTile(
                    title: Text(names[id] ?? id),
                    subtitle: SelectableText(
                      [
                        t.nightReview,
                        ...?o.steps[id],
                        for (final j in jobs.where(
                          (j) => j['project'] == id,
                        )) ...[
                          for (final item in vm.sessionFor(j)?.plan ?? [])
                            '${item.done ? "✓" : "○"} ${item.text}',
                          vm.progress(j),
                        ],
                      ].join('\n'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget credits() {
    final waiting = creating
        ? <SupervisorMap>[]
        : vm.jobs.where((j) => j['phase'] == 'credits').toList();
    return Card(
      child: ExpansionTile(
        initiallyExpanded: waiting.isNotEmpty,
        leading: const Icon(Icons.bolt),
        title: Text(t.nightCredits),
        subtitle: Text(waiting.isEmpty ? t.nightIdle : t.supervisorCredits),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (vm.linked && !creating)
            PlanUsageBlock(
              onOpenMachine: () => showFormPanel<void>(
                context,
                width: 820,
                child: const MachineScreen(),
              ),
            ),
          for (final j in waiting)
            Builder(
              builder: (_) {
                final last = vm.sessionFor(j)?.messages.lastOrNull;
                if (last == null) return Text(t.supervisorCredits);
                final minutes = int.tryParse(
                  RegExp(
                        r'cada (\d+) minutos',
                      ).firstMatch(last.text)?.group(1) ??
                      '',
                );
                if (minutes == null || minutes <= 0) return Text(last.text);
                final seconds = minutes * 60;
                final remaining =
                    seconds -
                    DateTime.now().difference(last.timestamp).inSeconds %
                        seconds;
                final after = DateTime.now().add(Duration(seconds: remaining));
                return ListTile(
                  title: Text(last.text),
                  subtitle: Text(
                    '${t.nightReset} · ${after.isBefore(vm.until!) ? "${t.nightRetry} ${remaining ~/ 60}m ${remaining % 60}s" : t.nightCut}',
                  ),
                );
              },
            ),
          if (waiting.isNotEmpty) _CheckLabel(t.nightSaved),
          CheckboxListTile(
            value: creating ? creditsEnabled : vm.autoResume,
            title: Text(t.nightAuto),
            onChanged: (value) => creating
                ? setState(() => creditsEnabled = value ?? true)
                : vm.configure(credits: value),
          ),
          CheckboxListTile(
            value: creating ? restart : vm.recover,
            title: Text(t.nightRecovery),
            onChanged: (value) => creating
                ? setState(() => restart = value ?? true)
                : vm.configure(restart: value),
          ),
          CheckboxListTile(
            value: creating ? summary : vm.report,
            title: Text(t.nightSummary),
            onChanged: (value) => creating
                ? setState(() => summary = value ?? true)
                : vm.configure(summary: value),
          ),
          _CheckLabel(t.nightKeep),
          const SizedBox(height: 8),
          Text(t.nightProvider),
        ],
      ),
    );
  }

  List<SupervisorGoal> get current => vm.objectives.isNotEmpty
      ? vm.objectives
      : [
          for (final j in vm.jobs)
            SupervisorGoal(
              vm.projectName(j['project']),
              j['goal'],
              [j['project']],
              [],
              false,
              {},
            ),
        ];

  List<Project> get targets => [
    for (final id in drafts.expand((o) => o.repos))
      ...vm.projects.where((p) => p.id == id),
  ];
  Map<String, String> options(Project p) => {
    if (p.profileIds.isNotEmpty)
      for (final w in ProjectsStore.instance.choosableWorkflowsOf(p))
        if (p.workflowIds.contains(w.id)) w.id: w.name,
  };
  String? selectedWorkflow(Project p, Map<String, String> choices) {
    final chosen = workflows[p.id] ?? p.activeWorkflowId;
    return choices.containsKey(chosen)
        ? chosen
        : choices.length == 1
        ? choices.keys.single
        : null;
  }

  Future<void> launch() async {
    if (launching) return;
    setState(() {
      launching = true;
      error = null;
    });
    try {
      final selected = <String, String>{};
      if (delivery != 'local') {
        for (final p in targets) {
          final w = selectedWorkflow(p, options(p));
          if (w == null) throw StateError('${p.name} · ${t.fleetNoFlow}');
          selected[p.id] = w;
        }
      }
      final run = await widget.fleet.start(
        title: name.text,
        parallel: limit,
        autonomous: autonomous,
        tokenBudget: budget,
        credits: creditsEnabled,
        recover: restart,
        report: summary,
        until: untilDone && drafts.any((d) => d.queue.isNotEmpty)
            ? DateTime.now().add(SupervisorQueue.horizon)
            : nextSupervisorCutoff(DateTime.now(), time),
        objectives: [
          for (final d in drafts)
            SupervisorGoal(
              d.group,
              d.text,
              d.repos,
              d.sources,
              d.existing,
              d.steps,
              workflows: {
                for (final id in d.repos)
                  if (selected[id] != null) id: selected[id]!,
              },
              delivery: delivery,
              queue: d.queue,
              source: d.source,
            ),
        ],
      );
      if (!mounted) return;
      drafts.clear();
      name.clear();
      workflows.clear();
      await save();
      if (mounted) widget.started(run);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => launching = false);
    }
  }

  Widget workflow(Project p) {
    final choices = options(p);
    if (choices.isEmpty) {
      return Text(
        '${p.name} · ${t.fleetNoFlow}',
        style: TextStyle(color: Colors.red.shade200),
      );
    }
    return DropdownButtonFormField<String>(
      key: ValueKey(p.id),
      initialValue: selectedWorkflow(p, choices),
      isExpanded: true,
      decoration: InputDecoration(labelText: p.name),
      items: [
        for (final o in choices.entries)
          DropdownMenuItem(
            value: o.key,
            child: Text(o.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() => workflows[p.id] = v);
          unawaited(save());
        }
      },
    );
  }

  Widget budgetControl() {
    final value = creating ? budget : vm.tokenBudget;
    final values = <int>{
      0,
      100000,
      500000,
      1000000,
      5000000,
      10000000,
      value,
    }.toList()..sort();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t.fleetBudget),
      subtitle: Text(t.fleetBudgetHelp),
      trailing: DropdownButton<int>(
        value: value,
        items: [
          for (final i in values)
            DropdownMenuItem(
              value: i,
              child: Text(i == 0 ? t.fleetUnlimited : '$i'),
            ),
        ],
        onChanged: (v) {
          if (v == null) return;
          if (creating) {
            setState(() => budget = v);
            unawaited(save());
          } else {
            unawaited(vm.configure(budget: v));
          }
        },
      ),
    );
  }

  Widget autonomy() => SwitchListTile(
    title: Text(t.fleetAuto),
    contentPadding: EdgeInsets.zero,
    value: creating ? autonomous : vm.autonomous,
    onChanged: (v) {
      if (creating) {
        setState(() => autonomous = v);
        unawaited(save());
      } else {
        unawaited(vm.configure(auto: v));
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    if (!creating) return _detail();
    final enabled =
        widget.fleet.ready &&
        !loading &&
        !launching &&
        drafts.expand((o) => o.repos).length < 8;
    final canStart =
        drafts.isNotEmpty &&
        widget.fleet.ready &&
        !launching &&
        (delivery == 'local' ||
            targets.every((p) => selectedWorkflow(p, options(p)) != null));
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        leading: BackButton(onPressed: widget.close),
        title: Text(t.fleetNew),
        shape: const Border(bottom: BorderSide(color: AppColors.rule)),
        actions: [
          FilledButton.tonalIcon(
            onPressed: enabled ? () => edit() : null,
            icon: const Icon(Icons.add),
            label: Text(t.nightNew),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(22),
                    children: [
                      TextField(
                        controller: name,
                        maxLength: 80,
                        onChanged: (_) => unawaited(save()),
                        decoration: InputDecoration(
                          labelText: t.fleetName,
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        t.nightObjectives,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      if (drafts.isEmpty)
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.add_circle_outline,
                              color: AppColors.brass,
                            ),
                            title: Text(t.nightPending),
                            subtitle: Text(t.nightAsk),
                            onTap: enabled ? () => edit() : null,
                          ),
                        ),
                      for (final d in drafts) objective(d, live: false),
                      const Divider(height: 36),
                      Text(
                        t.fleetDelivery,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          for (final e in {
                            'local': t.fleetLocal,
                            'pr': t.fleetDraft,
                            'merge': t.fleetMerge,
                          }.entries)
                            ChoiceChip(
                              label: Text(e.value),
                              selected: delivery == e.key,
                              onSelected: (_) =>
                                  setState(() => delivery = e.key),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        delivery == 'local' ? t.fleetIsolated : t.fleetHelper,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (delivery == 'merge')
                        Text(
                          t.fleetGate,
                          style: const TextStyle(color: AppColors.brass),
                        ),
                      if (delivery != 'local')
                        for (final p in targets) workflow(p),
                      const Divider(height: 34),
                      Text(
                        t.nightSettings,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      overview(),
                      if (drafts.any((d) => d.queue.isNotEmpty)) ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(t.queueUntilDone),
                          subtitle: Text(t.queueUntilDoneHelp),
                          value: untilDone,
                          onChanged: (v) => setState(() => untilDone = v),
                        ),
                        if (delivery != 'merge')
                          Text(
                            t.queueNeedsMerge,
                            style: const TextStyle(color: AppColors.brass),
                          ),
                      ],
                      _CheckLabel(t.nightCut),
                      autonomy(),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(t.fleetBudget),
                        subtitle: Text(
                          budget == 0 ? t.fleetUnlimited : '$budget',
                        ),
                        children: [budgetControl()],
                      ),
                      credits(),
                      const SizedBox(height: 10),
                      Text(
                        t.nightLocal,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      error!,
                      style: TextStyle(color: Colors.red.shade200),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: FilledButton.icon(
                    onPressed: canStart ? launch : null,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(t.nightStart),
                  ),
                ),
              ],
            ),
    );
  }
}

class _QueueList extends StatelessWidget {
  const _QueueList(this.items);
  final List<SupervisorMap> items;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(
      '${AppLocalizations.of(context).queueTasks} · ${items.where(SupervisorQueue.settled).length}/${items.length}',
    ),
    children: [
      for (final item in items)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            '${item['key']} · ${item['title']}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: item['pr'] == null && item['note'] == null
              ? null
              : SelectableText([?item['pr'], ?item['note']].join('\n')),
          trailing: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: _StateLabel(item['state']),
          ),
        ),
    ],
  );
}

class _CheckLabel extends StatelessWidget {
  const _CheckLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.check_circle_outline, size: 17, color: Colors.teal),
      const SizedBox(width: 6),
      Flexible(child: Text(text)),
    ],
  );
}
