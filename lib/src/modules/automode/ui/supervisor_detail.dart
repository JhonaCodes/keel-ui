part of 'supervisor_screen.dart';

extension _RunDetail on _Screen {
  Widget _detail() {
    final run = vm;
    final delivery = run.objectives.map((o) => o.delivery).toSet();
    final sessions = Tab(text: t.fleetSessions);
    final activity = Tab(text: t.fleetTimeline);
    final tabs = [
      sessions,
      activity,
      if (run.active) Tab(text: t.fleetSettings),
      if (run.finalReport != null) Tab(text: t.nightReport),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          leading: BackButton(onPressed: widget.close),
          title: Text(
            run.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          shape: const Border(bottom: BorderSide(color: AppColors.rule)),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 20,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _StateLabel(run.status),
                      Text(
                        '${t.fleetSessions}  ${run.occupied}/${run.parallel}',
                      ),
                      Text(
                        delivery.contains('merge')
                            ? t.fleetMerge
                            : delivery.contains('pr')
                            ? t.fleetDraft
                            : t.fleetLocal,
                      ),
                      Text(run.autonomous ? 'YOLO' : t.fleetAsk),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 18,
                    runSpacing: 4,
                    children: [
                      Text('${t.nightFrom}  ${_date(context, run.started)}'),
                      Text(
                        '${t.supervisorUntil}  ${_date(context, run.until)}',
                      ),
                      if (run.ended != null)
                        Text('${t.nightEnd}  ${_date(context, run.ended)}'),
                      Text(
                        '${run.usedTokens}${run.tokenBudget > 0 ? ' / ${run.tokenBudget}' : ''} tokens',
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  SelectableText(
                    'ID   ${run.id}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  if (run.offline) Text(t.supervisorOffline),
                  if (run.overBudget && run.active) Text(t.fleetBudgetHelp),
                ],
              ),
            ),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: tabs,
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      for (final o in current) objective(o, live: true),
                      if (run.active &&
                          run.jobs.any((j) => j['phase'] == 'queued'))
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(t.fleetWaiting),
                        ),
                    ],
                  ),
                  _Activity(run),
                  if (run.active)
                    ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        autonomy(),
                        budgetControl(),
                        credits(),
                        const SizedBox(height: 16),
                        _CheckLabel(t.nightCut),
                        const SizedBox(height: 12),
                        Text(t.nightLocal),
                      ],
                    ),
                  if (run.finalReport != null)
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: SelectableText(run.finalReport!),
                    ),
                ],
              ),
            ),
            if (run.continuation case final next?)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => widget.started(next),
                    label: Text(
                      '${t.fleetResumed} · ${_date(context, next.started)}',
                    ),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                  ),
                ),
              ),
            if (run.canRecoverInterrupted || launching || error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(error ?? t.fleetResumeHelp),
                    FilledButton.icon(
                      onPressed: launching || !run.canRecoverInterrupted
                          ? null
                          : _recover,
                      icon: const Icon(Icons.restore, size: 18),
                      label: Text(t.fleetResumeInterrupted),
                    ),
                  ],
                ),
              ),
            if (run.active) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _RunActions(run: run),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Activity extends StatelessWidget {
  const _Activity(this.run);
  final DesktopSupervisor run;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (run.events.isEmpty) return Center(child: Text(t.fleetNoLog));
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: run.events.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final e = run.events[run.events.length - 1 - i];
        final when = DateTime.tryParse(e['at'] ?? '')?.toLocal();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _date(context, when),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  _StateLabel(e['event']),
                  if (e['project'] != null) Text(run.projectName(e['project'])),
                ],
              ),
              if (e['detail'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: SelectableText(e['detail']),
                ),
            ],
          ),
        );
      },
    );
  }
}
