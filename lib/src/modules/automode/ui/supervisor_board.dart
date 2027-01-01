part of 'supervisor_screen.dart';

String _label(AppLocalizations t, String status) => switch (status) {
  'created' => t.fleetCreated,
  'configured' => t.fleetConfigured,
  'advice' => t.fleetAdvised,
  'answered' => t.fleetAnswered,
  'denied' => t.fleetDenied,
  'reopened' => t.fleetReopened,
  'repair' => t.fleetRepair,
  'approved' => t.fleetApproved,
  'resumed' => t.fleetResumed,
  'paused' => t.nightPaused,
  'draining' => t.fleetClosing,
  'offline' => t.fleetOffline,
  'budget' => t.fleetLimit,
  'escalated' || 'decision' => t.fleetNeeds,
  'cutoff' => t.fleetClosed,
  'cancelled' => t.fleetStopped,
  'cancelling' => t.supervisorStopping,
  'queued' => t.supervisorQueued,
  'starting' => t.supervisorStarting,
  'running' => t.supervisorRunning,
  'waiting' => t.supervisorWaiting,
  'credits' => t.supervisorCredits,
  'finished' => t.fleetDone,
  'partial' => t.queuePartial,
  'task_done' || 'done' => t.queueDone,
  'task_delivered' || 'delivered' => t.queueDelivered,
  'task_blocked' || 'blocked' => t.queueBlocked,
  'task_pending' => t.queueRetry,
  'pending' => t.supervisorQueued,
  'active' => t.supervisorRunning,
  'parked' => t.queueParked,
  'stuck' => t.queueStuck,
  'stopped' => t.supervisorStopped,
  _ => t.fleetFail,
};

class _StateLabel extends StatelessWidget {
  const _StateLabel(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (status) {
      'failed' ||
      'task_failed' ||
      'stuck' ||
      'offline' ||
      'error' ||
      'denied' => (Icons.error_outline, Colors.red.shade200),
      'running' ||
      'active' ||
      'resumed' => (Icons.play_circle_outline, Colors.tealAccent.shade100),
      'approved' ||
      'done' ||
      'task_done' ||
      'finished' => (Icons.check_circle_outline, Colors.green.shade300),
      'decision' ||
      'escalated' ||
      'parked' ||
      'partial' ||
      'blocked' ||
      'task_blocked' ||
      'delivered' ||
      'task_delivered' => (Icons.help_outline, AppColors.brass),
      'credits' || 'budget' => (Icons.bolt, AppColors.brass),
      'paused' => (Icons.pause_circle_outline, Colors.lightBlue.shade200),
      'cancelled' || 'stopped' => (Icons.cancel_outlined, AppColors.inkSoft),
      _ => (Icons.schedule, AppColors.inkSoft),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            _label(AppLocalizations.of(context), status),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

String _date(BuildContext context, DateTime? d) => d == null
    ? '—'
    : '${MaterialLocalizations.of(context).formatShortDate(d)} · ${TimeOfDay.fromDateTime(d).format(context)}';

class SupervisorScreen extends StatefulWidget {
  const SupervisorScreen({super.key, this.fleet});
  final SupervisorFleet? fleet;
  @override
  State<SupervisorScreen> createState() => _Board();
}

class _Board extends State<SupervisorScreen> {
  SupervisorFleet get fleet => widget.fleet ?? SupervisorFleet.instance;
  bool history = false, creating = false, attentionOnly = false;
  String? selected;
  final filter = TextEditingController();
  final scroll = ScrollController(keepScrollOffset: true);
  @override
  void dispose() {
    filter.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: fleet,
    builder: (context, _) {
      final t = AppLocalizations.of(context);
      final all = fleet.runs;
      final current = all.where((r) => r.id == selected).firstOrNull;
      if (creating || current != null) {
        return _RunEditor(
          key: ValueKey(current?.id),
          fleet: fleet,
          run: current,
          close: () => setState(() {
            creating = false;
            if (current != null && !current.active) history = true;
            selected = null;
          }),
          started: (run) => setState(() {
            creating = false;
            selected = run.id;
            history = false;
            attentionOnly = false;
            filter.clear();
          }),
        );
      }
      final active = all.where((r) => r.active).length;
      final query = filter.text.trim().toLowerCase();
      final visible = all
          .where(
            (r) =>
                r.active != history &&
                (history ||
                    !attentionOnly ||
                    const {
                      'decision',
                      'offline',
                      'budget',
                      'waiting',
                      'credits',
                    }.contains(r.status)) &&
                (query.isEmpty ||
                    [
                      r.title,
                      r.id,
                      _label(t, r.status),
                      for (final j in r.jobs) ...[
                        r.projectName(j['project']),
                        j['goal'],
                      ],
                    ].join(' ').toLowerCase().contains(query)),
          )
          .toList();
      final filtered = query.isNotEmpty || (!history && attentionOnly);
      void switchView(bool past) => setState(() {
        history = past;
        attentionOnly = false;
        filter.clear();
      });
      Widget tab(bool past, String name, int count) => TextButton(
        onPressed: () => switchView(past),
        style: TextButton.styleFrom(
          foregroundColor: history == past
              ? AppColors.brass
              : AppColors.inkSoft,
          backgroundColor: history == past
              ? AppColors.brass.withValues(alpha: .11)
              : Colors.transparent,
        ),
        child: Text('$name · $count'),
      );
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          title: Text(
            t.supervisorTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          shape: const Border(bottom: BorderSide(color: AppColors.rule)),
          actions: [
            FilledButton.icon(
              key: const ValueKey('new-supervisor'),
              onPressed: fleet.ready
                  ? () => setState(() => creating = true)
                  : null,
              icon: const Icon(Icons.add, size: 18),
              label: Text(t.fleetNew),
            ),
            const SizedBox(width: 18),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      tab(false, t.fleetActive, active),
                      tab(true, t.fleetHistory, all.length - active),
                    ],
                  ),
                  if (fleet.ready)
                    Tooltip(
                      message: t.fleetSlots,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.memory,
                            size: 18,
                            color: AppColors.inkSoft,
                          ),
                          const SizedBox(width: 7),
                          Text('${t.fleetCapacity}  ${fleet.used} / '),
                          DropdownButton<int>(
                            isDense: true,
                            value: fleet.capacity,
                            items: [
                              for (int i = 1; i <= 8; i++)
                                DropdownMenuItem(value: i, child: Text('$i')),
                            ],
                            onChanged: (v) async {
                              if (v == null) return;
                              try {
                                await fleet.setCapacity(v);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(t.fleetOffline)),
                                  );
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (!fleet.ready)
                Text(fleet.restoreError ? t.fleetRestore : t.supervisorLink),
              if (all.isNotEmpty)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: filter,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: t.fleetSearch,
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 18),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () => setState(filter.clear),
                                  icon: const Icon(Icons.close, size: 16),
                                ),
                        ),
                      ),
                    ),
                    if (!history) ...[
                      const SizedBox(width: 10),
                      FilterChip(
                        label: Text(t.fleetPending),
                        selected: attentionOnly,
                        onSelected: (v) => setState(() => attentionOnly = v),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 12),
              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                filtered
                                    ? Icons.search_off
                                    : history
                                    ? Icons.history
                                    : Icons.dark_mode_outlined,
                                size: 34,
                                color: AppColors.brass,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                filtered
                                    ? t.fleetNothing
                                    : history
                                    ? t.fleetEmptyPast
                                    : t.fleetEmpty,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              if (!filtered)
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 390,
                                  ),
                                  child: Text(
                                    history
                                        ? t.fleetHistoryHint
                                        : t.fleetEmptyHelp,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scroll,
                        key: PageStorageKey(history),
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) => _RunRow(
                          key: ValueKey(visible[i].id),
                          run: visible[i],
                          open: () => setState(() => selected = visible[i].id),
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _RunRow extends StatelessWidget {
  const _RunRow({super.key, required this.run, required this.open});
  final DesktopSupervisor run;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final jobs = run.jobs;
    final names = jobs.map((j) => run.projectName(j['project'])).join(' · ');
    final done = jobs.where((j) => j['phase'] == 'finished').length;
    final queue = jobs.expand(SupervisorQueue.of).toList();
    final hint =
        run.attention ?? (run.status == 'queued' ? t.fleetWaiting : null);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 5,
          children: [
            Text(
              run.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            _StateLabel(run.continuation != null ? 'resumed' : run.status),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          jobs.map((j) => j['goal']).toSet().join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Text(
          [
            if (names != run.title) names,
            '${t.nightRepos} $done/${jobs.length}',
            if (queue.isNotEmpty)
              '${t.queueTasks} ${queue.where(SupervisorQueue.settled).length}/${queue.length}',
            if (run.active)
              '${t.fleetSessions} ${run.occupied}/${run.parallel}',
            '${run.active ? t.nightEnd : t.nightFrom} ${_date(context, run.active ? run.until : run.started)}',
          ].join('   ·   '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.inkSoft, fontSize: 12),
        ),
        if (hint != null && run.active)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.brass, fontSize: 12),
            ),
          ),
      ],
    );
    return InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
        child: LayoutBuilder(
          builder: (_, box) {
            if (box.maxWidth < 670) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  details,
                  if (run.active)
                    Align(
                      alignment: Alignment.centerRight,
                      child: _RunActions(run: run),
                    ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: details),
                if (run.active)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 275),
                    child: _RunActions(run: run),
                  ),
                IconButton(
                  onPressed: open,
                  tooltip: t.nightDetails,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RunActions extends StatefulWidget {
  const _RunActions({required this.run});
  final DesktopSupervisor run;
  @override
  State<_RunActions> createState() => _Actions();
}

class _Actions extends State<_RunActions> {
  bool confirm = false, working = false;
  String? error;
  Future<void> act(Future<void> Function() fn) async {
    if (working) return;
    setState(() {
      working = true;
      error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = widget.run, t = AppLocalizations.of(context);
    if (run.stopping) return Text(t.supervisorStopping);
    if (working) {
      return const SizedBox.square(
        dimension: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (confirm) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${t.fleetStop} · ${run.title}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(t.fleetStopHelp, style: Theme.of(context).textTheme.bodySmall),
          Wrap(
            spacing: 6,
            children: [
              TextButton(
                onPressed: () => setState(() => confirm = false),
                child: Text(t.fleetKeep),
              ),
              FilledButton(
                onPressed: () => act(run.stop),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade200,
                  foregroundColor: AppColors.bg,
                ),
                child: Text(t.fleetCancel),
              ),
            ],
          ),
          if (error != null) Text(error!),
        ],
      );
    }
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!run.expired)
          OutlinedButton.icon(
            onPressed: run.paused && (run.busy || run.overBudget)
                ? null
                : () => act(run.paused ? run.resumeRun : run.pauseRun),
            icon: Icon(run.paused ? Icons.play_arrow : Icons.pause, size: 16),
            label: Text(run.paused ? t.nightResume : t.nightPause),
          ),
        IconButton(
          tooltip: t.fleetStop,
          onPressed: () => setState(() => confirm = true),
          icon: Icon(
            Icons.stop_circle_outlined,
            color: Colors.red.shade200,
            size: 21,
          ),
        ),
        if (error != null) Text(error!),
      ],
    );
  }
}
