import 'package:flutter/material.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';

DateTime nextSupervisorCutoff(DateTime now, TimeOfDay time) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return today.isAfter(now)
      ? today
      : DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
}

class SupervisorPanel extends StatefulWidget {
  const SupervisorPanel({super.key, this.controller});
  final DesktopSupervisor? controller;
  @override
  State<SupervisorPanel> createState() => _SupervisorPanelState();
}

class _SupervisorPanelState extends State<SupervisorPanel> {
  String? group;
  final goals = <String, String>{};
  DesktopSupervisor get vm => widget.controller ?? DesktopSupervisor.instance;
  TimeOfDay cutoff = const TimeOfDay(hour: 10, minute: 0);

  String label(AppLocalizations t, String phase) => switch (phase) {
    'queued' => t.supervisorQueued,
    'starting' => t.supervisorStarting,
    'running' => t.supervisorRunning,
    'waiting' => t.supervisorWaiting,
    'credits' => t.supervisorCredits,
    'finished' => t.supervisorFinished,
    'stopped' => t.supervisorStopped,
    _ => t.supervisorFailed,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vm,
    builder: (context, _) {
      final t = AppLocalizations.of(context);
      final fmt = MaterialLocalizations.of(context);
      final end = vm.active
          ? vm.until!
          : nextSupervisorCutoff(DateTime.now(), cutoff);
      final names = vm.linked
          ? {for (final p in vm.projects) p.id: p.name}
          : <String, String>{};
      final selected = vm.groups.where((g) => g.id == group).firstOrNull;
      final available =
          names.keys
              .where(
                (id) =>
                    !goals.containsKey(id) &&
                    (selected == null || selected.memberIds.contains(id)),
              )
              .toList()
            ..sort((a, b) => names[a]!.compareTo(names[b]!));
      return Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 12),
        child: ExpansionTile(
          initiallyExpanded: vm.active,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Icon(vm.active ? Icons.timelapse : Icons.bedtime_outlined),
          title: Text(t.supervisorTitle),
          subtitle: vm.active
              ? Text(
                  '${t.supervisorUntil} ${fmt.formatShortDate(end)} · ${TimeOfDay.fromDateTime(end).format(context)}',
                )
              : null,
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!vm.linked)
              Text(t.supervisorLink)
            else ...[
              if (vm.offline)
                Text(
                  t.supervisorOffline,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (vm.stopping) Text(t.supervisorStopping),
              for (final job in vm.jobs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(names[job['project']] ?? job['project']),
                  subtitle: Text(
                    '${label(t, job["phase"])}\n${vm.progress(job)}',
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: job['session'] == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.open_in_new),
                          tooltip: t.supervisorOpen,
                          onPressed: () {
                            final store = ProjectsStore.instance;
                            store.selectProject(job['project']);
                            store.selectSession(job['project'], job['session']);
                          },
                        ),
                ),
              if (vm.active)
                OutlinedButton(
                  onPressed: vm.stopping ? null : vm.stop,
                  child: Text(t.supervisorStop),
                )
              else ...[
                Text(
                  t.supervisorHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (vm.groups.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final g in vm.groups.where(
                        (g) => g.memberIds.any(names.containsKey),
                      ))
                        ChoiceChip(
                          label: Text(g.name),
                          selected: g.id == group,
                          onSelected: (value) =>
                              setState(() => group = value ? g.id : null),
                        ),
                    ],
                  ),
                if (goals.length < 8)
                  DropdownButton<String>(
                    isExpanded: true,
                    hint: Text(t.supervisorAdd),
                    items: [
                      for (final id in available)
                        DropdownMenuItem(
                          value: id,
                          child: Text(
                            names[id]!,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      if (id != null) setState(() => goals[id] = '');
                    },
                  ),
                for (final id in goals.keys)
                  Padding(
                    key: ValueKey(id),
                    padding: const EdgeInsets.only(top: 12),
                    child: TextFormField(
                      initialValue: goals[id],
                      minLines: 2,
                      maxLines: 6,
                      maxLength: 1900,
                      decoration: InputDecoration(
                        labelText: names[id] ?? id,
                        hintText: t.supervisorGoal,
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: t.supervisorRemove,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => goals.remove(id)),
                        ),
                      ),
                      onChanged: (value) => setState(() => goals[id] = value),
                    ),
                  ),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    const Icon(Icons.schedule),
                    Text('${t.supervisorUntil} ${fmt.formatShortDate(end)}'),
                    SupervisorTime(
                      value: cutoff,
                      onChanged: (next) => setState(() => cutoff = next),
                    ),
                  ],
                ),
                FilledButton(
                  onPressed:
                      vm.busy ||
                          goals.isEmpty ||
                          goals.values.any((v) => v.trim().isEmpty)
                      ? null
                      : () async {
                          if (!end.isAfter(DateTime.now())) {
                            setState(() {});
                            return;
                          }
                          await vm.start(end, goals);
                          if (mounted && vm.active) setState(goals.clear);
                        },
                  child: Text(t.supervisorStart),
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}

class SupervisorTime extends StatelessWidget {
  const SupervisorTime({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget field(int current, int count, ValueChanged<int> select) =>
        DropdownButton<int>(
          value: current,
          isDense: true,
          menuMaxHeight: 300,
          items: [
            for (var i = 0; i < count; i++)
              DropdownMenuItem(
                value: i,
                child: Text(i.toString().padLeft(2, '0')),
              ),
          ],
          onChanged: (v) {
            if (v != null) select(v);
          },
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        field(value.hour, 24, (h) => onChanged(value.replacing(hour: h))),
        const Text(' : '),
        field(value.minute, 60, (m) => onChanged(value.replacing(minute: m))),
      ],
    );
  }
}
