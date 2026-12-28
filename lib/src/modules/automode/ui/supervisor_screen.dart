import 'dart:async';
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

Future<void> openSupervisor(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const SupervisorScreen(),
);

class SupervisorScreen extends StatefulWidget {
  const SupervisorScreen({super.key, this.controller});
  final DesktopSupervisor? controller;
  @override
  State<SupervisorScreen> createState() => _Screen();
}

class _Screen extends State<SupervisorScreen> {
  DesktopSupervisor get vm => widget.controller ?? DesktopSupervisor.instance;
  final drafts = <SupervisorGoal>[];
  int limit = 3;
  TimeOfDay time = const TimeOfDay(hour: 10, minute: 0);
  bool loading = true;
  AppLocalizations get t => AppLocalizations.of(context);
  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  Future<void> load() async {
    final data = await KeelStore.instance?.get('supervisor_drafts_v1');
    if (!mounted) return;
    if (data != null) {
      drafts.addAll([
        for (final o in data['goals'] ?? []) SupervisorGoal.read(o),
      ]);
      limit = (data['limit'] as int? ?? 3).clamp(1, 3);
      time = TimeOfDay(hour: data['hour'] ?? 10, minute: data['minute'] ?? 0);
    }
    setState(() => loading = false);
  }

  Future<void> save() async {
    await KeelStore.instance?.put('supervisor_drafts_v1', {
      'goals': [for (final o in drafts) o.toJson()],
      'limit': limit,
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
    final o = await showDialog<SupervisorGoal>(
      context: context,
      builder: (_) => _ObjectiveForm(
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
  Future<void> changeTime() async {
    final next = await showTimePicker(context: context, initialTime: time);
    if (next != null && mounted) {
      setState(() => time = next);
      await save();
    }
  }

  Widget metric(String name, String value, {VoidCallback? onTap}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: onTap == null
                  ? null
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    ),
  );

  Widget overview() {
    final end = vm.active
        ? vm.until!
        : nextSupervisorCutoff(DateTime.now(), time);
    final state = vm.active && vm.expired
        ? t.nightDone
        : vm.stopping
        ? t.supervisorStopping
        : vm.paused
        ? t.nightPaused
        : vm.active
        ? t.nightActive
        : t.nightReady;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.dark_mode_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t.nightRun,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(
                  Icons.circle,
                  size: 10,
                  color: vm.active && !vm.paused ? Colors.teal : Colors.amber,
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(state)),
              ],
            ),
            const Divider(height: 28),
            Wrap(
              spacing: 22,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                metric(
                  t.nightFrom,
                  vm.active && vm.started != null
                      ? stamp(vm.started!)
                      : t.nightNow,
                ),
                metric(
                  t.nightEnd,
                  stamp(end),
                  onTap: vm.active ? null : changeTime,
                ),
                metric(t.nightFrequency, t.nightOnce),
                if (vm.active)
                  metric(t.nightLimit, '${vm.parallel}')
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(t.nightLimit),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: limit,
                        items: [
                          for (int i = 1; i <= 3; i++)
                            DropdownMenuItem(value: i, child: Text('$i')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => limit = v);
                            unawaited(save());
                          }
                        },
                      ),
                    ],
                  ),
              ],
            ),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                for (final text in [
                  if (vm.autoResume) t.nightAuto,
                  t.nightCut,
                  if (vm.report) t.nightSummary,
                ])
                  _CheckLabel(text),
              ],
            ),
            const SizedBox(height: 10),
            Text(t.nightLocal, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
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
    final total = plan.isEmpty ? jobs.length : plan.length;
    final done = plan.isEmpty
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
            Text(o.text),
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
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(t.nightDetails),
              children: [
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
    final waiting = vm.jobs.where((j) => j['phase'] == 'credits').toList();
    return Card(
      child: ExpansionTile(
        initiallyExpanded: waiting.isNotEmpty,
        leading: const Icon(Icons.bolt),
        title: Text(t.nightCredits),
        subtitle: Text(waiting.isEmpty ? t.nightIdle : t.supervisorCredits),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (vm.linked)
            PlanUsageBlock(
              onOpenMachine: () => showDialog<void>(
                context: context,
                builder: (_) => const MachineScreen(),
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
            value: vm.autoResume,
            title: Text(t.nightAuto),
            onChanged: (value) => vm.configure(credits: value),
          ),
          CheckboxListTile(
            value: vm.recover,
            title: Text(t.nightRecovery),
            onChanged: (value) => vm.configure(restart: value),
          ),
          CheckboxListTile(
            value: vm.report,
            title: Text(t.nightSummary),
            onChanged: (value) => vm.configure(summary: value),
          ),
          _CheckLabel(t.nightKeep),
          const SizedBox(height: 8),
          Text(t.nightProvider),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 910, maxHeight: 820),
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final live = vm.active;
          final current = vm.objectives.isNotEmpty
              ? vm.objectives
              : [
                  for (final j in vm.jobs)
                    SupervisorGoal(
                      vm.projects
                              .where((p) => p.id == j['project'])
                              .firstOrNull
                              ?.name ??
                          j['project'],
                      j['goal'],
                      [j['project']],
                      [],
                      false,
                      {},
                    ),
                ];
          final enabled =
              !loading &&
              vm.linked &&
              !live &&
              drafts.expand((o) => o.repos).length < 8;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.supervisorTitle,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    if (!live)
                      FilledButton.tonalIcon(
                        onPressed: enabled ? () => edit() : null,
                        icon: const Icon(Icons.add),
                        label: Text(t.nightNew),
                      ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      Localizations.localeOf(context).languageCode == 'es'
                          ? 'YOLO local · Corrección y revisión automáticas sin publicar'
                          : 'Local YOLO · Automatic repairs and reviews without publishing',
                    ),
                    if (!vm.linked) Text(t.supervisorLink),
                    if (vm.offline)
                      Text(
                        t.supervisorOffline,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    overview(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
                      child: Text(
                        t.nightObjectives,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    for (final o in live ? current : drafts)
                      objective(o, live: live),
                    if (!live && drafts.isEmpty)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.add_circle_outline),
                          title: Text(t.nightPending),
                          subtitle: Text(t.nightAsk),
                          onTap: enabled ? () => edit() : null,
                        ),
                      ),
                    credits(),
                    if (!live && vm.finalReport != null)
                      Card(
                        child: ExpansionTile(
                          title: Text(t.nightReport),
                          leading: const Icon(Icons.summarize_outlined),
                          childrenPadding: const EdgeInsets.all(16),
                          children: [SelectableText(vm.finalReport!)],
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 14,
                  children: [
                    if (live) ...[
                      OutlinedButton.icon(
                        onPressed: vm.busy || vm.stopping
                            ? null
                            : vm.paused
                            ? vm.resumeRun
                            : vm.pauseRun,
                        icon: Icon(vm.paused ? Icons.play_arrow : Icons.pause),
                        label: Text(vm.paused ? t.nightResume : t.nightPause),
                      ),
                      FilledButton.icon(
                        onPressed: vm.stopping ? null : vm.stop,
                        icon: const Icon(Icons.stop),
                        label: Text(t.supervisorStop),
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed:
                            !vm.linked ||
                                vm.offline ||
                                vm.busy ||
                                drafts.isEmpty
                            ? null
                            : () async {
                                await vm.launch(
                                  nextSupervisorCutoff(DateTime.now(), time),
                                  drafts,
                                  limit,
                                );
                                if (mounted && vm.active) {
                                  setState(drafts.clear);
                                  await save();
                                }
                              },
                        icon: const Icon(Icons.play_arrow),
                        label: Text(t.nightStart),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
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
