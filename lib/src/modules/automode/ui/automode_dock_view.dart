import 'package:flutter/material.dart';
import 'package:multiselect_field/multiselect_field.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/automode/model/automode_state.dart';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_header.dart';

/// El automode en la columna derecha: las escuchas de Linear y GitHub, los
/// tickets esperando «Iniciar trabajo» y los ya arrancados.
class AutomodeDockView extends StatefulWidget {
  const AutomodeDockView({super.key});

  @override
  State<AutomodeDockView> createState() => _AutomodeDockViewState();
}

class _AutomodeDockViewState extends State<AutomodeDockView> {
  /// Si el formulario de nueva escucha está abierto: estado de la vista, no
  /// del automode.
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<AutomodeViewModel, AutomodeState>(
      viewmodel: AutomodeService.instance.notifier,
      build: (state, viewmodel, keep) {
        final watchers = viewmodel.watcherViews;
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            DockHeader(
              title: t.automodeTitle,
              pill: DockPill(label: t.automodeWaiting(viewmodel.waitingCount)),
              actions: [
                DockHeaderAction(
                  tooltip: t.automodeRefresh,
                  icon: Icons.refresh,
                  onPressed: viewmodel.poll,
                ),
                DockHeaderAction(
                  tooltip: t.automodeAdd,
                  icon: Icons.add,
                  onPressed: () => setState(() => _adding = true),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                children: [
                  if (_adding)
                    _WatcherForm(onDone: () => setState(() => _adding = false)),
                  if (watchers.isEmpty && !_adding)
                    _AutomodeEmpty(onAdd: () => setState(() => _adding = true)),
                  ...watchers.map((view) => _WatcherSection(view: view)),
                ],
              ),
            ),
            _PollFooter(polling: state.polling, lastPollAt: state.lastPollAt),
          ],
        );
      },
    );
  }
}

class _AutomodeEmpty extends StatelessWidget {
  const _AutomodeEmpty({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
      child: Column(
        children: [
          Text(
            t.automodeEmptyTitle,
            textAlign: .center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: .w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.automodeEmptyBody,
            textAlign: .center,
            style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 14),
          _PrimaryButton(label: t.automodeAdd, onPressed: onAdd),
        ],
      ),
    );
  }
}

/// Una escucha: su encabezado con el filtro y el interruptor «Auto», el error
/// de la última lectura, los tickets esperando y los últimos arrancados.
class _WatcherSection extends StatelessWidget {
  const _WatcherSection({required this.view});

  final AutomodeWatcherView view;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = AutomodeService.instance.notifier;
    final watcher = view.watcher;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(color: AppColors.rule),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              _SourceBadge(source: watcher.source),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      '#${view.projectName}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: .w600,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      watcher.enabled
                          ? view.filterLabel
                          : '${view.filterLabel} · ${t.automodePaused}',
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: t.automodeAutoStart,
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Text(
                      t.automodeAuto,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.75,
                      child: Switch(
                        value: watcher.autoStart,
                        onChanged: (value) =>
                            viewmodel.setAutoStart(watcher, value),
                      ),
                    ),
                  ],
                ),
              ),
              _WatcherMenu(watcher: watcher),
            ],
          ),
          if (view.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                view.error,
                style: const TextStyle(fontSize: 12, color: AppColors.errInk),
              ),
            ),
          const SizedBox(height: 8),
          if (view.waiting.isEmpty)
            Text(
              t.automodeNoneWaiting,
              style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
            ),
          ...view.waiting.map((ticket) => _TicketCard(ticket: ticket)),
          if (view.started.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              t.automodeStarted,
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
            ),
            ...view.started.map((ticket) => _StartedRow(ticket: ticket)),
          ],
        ],
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.source});

  final TicketSource source;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: .center,
      decoration: BoxDecoration(
        color: AppColors.raise,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        switch (source) {
          TicketSource.linear => 'L',
          TicketSource.github => 'GH',
        },
        style: const TextStyle(
          fontSize: 10,
          fontWeight: .w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _WatcherMenu extends StatelessWidget {
  const _WatcherMenu({required this.watcher});

  final AutomodeWatcher watcher;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = AutomodeService.instance.notifier;
    return PopupMenuButton<VoidCallback>(
      icon: const Icon(Icons.more_horiz, size: 16),
      iconColor: AppColors.inkSoft,
      padding: .zero,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: () => viewmodel.setEnabled(watcher, !watcher.enabled),
          child: Text(watcher.enabled ? t.automodePause : t.automodeResume),
        ),
        PopupMenuItem(
          value: () => viewmodel.removeWatcher(watcher),
          child: Text(t.automodeRemove),
        ),
      ],
    );
  }
}

/// Un ticket esperando: clave, título, etiquetas y las dos acciones.
class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});

  final AutomodeTicket ticket;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = AutomodeService.instance.notifier;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(color: AppColors.rule),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${ticket.key}  ',
                  style: const TextStyle(
                    fontWeight: .w700,
                    color: AppColors.brass,
                  ),
                ),
                TextSpan(text: ticket.title),
              ],
            ),
            style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
          ),
          if (ticket.labels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                ...ticket.labels.map((label) => _LabelChip(label: label)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _PrimaryButton(
                label: t.automodeStart,
                onPressed: () => viewmodel.start(ticket),
              ),
              _SecondaryButton(
                label: t.automodeDismiss,
                onPressed: () => viewmodel.dismiss(ticket),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.rule),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
    ),
  );
}

/// Un ticket ya arrancado: un clic vuelve a su conversación de Keel AI.
class _StartedRow extends StatelessWidget {
  const _StartedRow({required this.ticket});

  final AutomodeTicket ticket;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () =>
          AutomodeService.instance.notifier.openTicketConversation(ticket),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            const Icon(Icons.check, size: 13, color: AppColors.added),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${ticket.key} · ${ticket.title}',
                maxLines: 1,
                overflow: .ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El alta de una escucha: fuente, proyecto de Keel, filtro y «Auto».
class _WatcherForm extends StatefulWidget {
  const _WatcherForm({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_WatcherForm> createState() => _WatcherFormState();
}

class _WatcherFormState extends State<_WatcherForm> {
  TicketSource _source = TicketSource.linear;
  String _projectId = '';
  String _sourceName = '';
  List<String> _labels = const [];
  bool _autoStart = false;
  String _problem = '';

  @override
  void initState() {
    super.initState();
    AutomodeService.instance.notifier.loadSourceOptions(_source);
  }

  void _pickSource(TicketSource source) {
    setState(() {
      _source = source;
      _sourceName = '';
      _labels = const [];
    });
    AutomodeService.instance.notifier.loadSourceOptions(source);
  }

  void _pickSourceName(String name) {
    setState(() => _sourceName = name);
    if (_source == TicketSource.github) {
      setState(() => _labels = const []);
      AutomodeService.instance.notifier.loadRepoLabels(name);
    }
  }

  Future<void> _save() async {
    final problem = await AutomodeService.instance.notifier.addWatcher(
      source: _source,
      keelProjectId: _projectId,
      linearProject: _source == TicketSource.linear ? _sourceName : '',
      githubRepo: _source == TicketSource.github ? _sourceName : '',
      labels: _labels,
      autoStart: _autoStart,
    );
    if (!mounted) return;
    if (problem == null) {
      widget.onDone();
      return;
    }
    setState(() => _problem = problem);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = AutomodeService.instance.notifier;
    final projects = viewmodel.projectOptions;
    final options = viewmodel.data;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(color: AppColors.brass),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          SegmentedButton<TicketSource>(
            segments: [
              ButtonSegment(
                value: TicketSource.linear,
                label: Text(t.automodeSourceLinear),
              ),
              ButtonSegment(
                value: TicketSource.github,
                label: Text(t.automodeSourceGithub),
              ),
            ],
            selected: {_source},
            showSelectedIcon: false,
            onSelectionChanged: (picked) => _pickSource(picked.first),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _projectId.isEmpty ? null : _projectId,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.automodeProject),
            items: [
              ...projects.map(
                (project) => DropdownMenuItem(
                  value: project.id,
                  child: Text('#${project.name}'),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _projectId = value ?? ''),
          ),
          const SizedBox(height: 8),
          if (options.loadingOptions)
            const LinearProgressIndicator(minHeight: 2)
          else if (options.optionsError.isNotEmpty)
            Text(
              options.optionsError,
              style: const TextStyle(fontSize: 12, color: AppColors.errInk),
            )
          else ...[
            _FieldLabel(
              text: switch (_source) {
                TicketSource.linear => t.automodeLinearProject,
                TicketSource.github => t.automodeGithubRepo,
              },
            ),
            MultiSelectField<String>(
              key: ValueKey(
                'source-${_source.name}-${options.sourceOptions.length}',
              ),
              data: () => viewmodel.sourceChoices,
              singleSelection: true,
              useTextFilter: true,
              closeOnSelect: true,
              title: (isEmpty) => Text(
                isEmpty ? t.automodeSearchPick : _sourceName,
                style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
              ),
              onSelect: (selected, isFromDefault) {
                if (isFromDefault) return;
                _pickSourceName(selected.firstOrNull?.metadata ?? '');
              },
            ),
            const SizedBox(height: 10),
            _FieldLabel(text: t.automodeLabels),
            MultiSelectField<String>(
              key: ValueKey(
                'labels-${_source.name}-$_sourceName-${options.labelOptions.length}',
              ),
              data: () => viewmodel.labelChoices,
              useTextFilter: true,
              title: (isEmpty) => Text(
                isEmpty ? t.automodeSearchPick : _labels.join(', '),
                style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
              ),
              onSelect: (selected, isFromDefault) {
                if (isFromDefault) return;
                setState(
                  () => _labels = selected
                      .map((choice) => choice.metadata)
                      .nonNulls
                      .toList(),
                );
              },
            ),
          ],
          const SizedBox(height: 4),
          CheckboxListTile(
            value: _autoStart,
            onChanged: (value) => setState(() => _autoStart = value ?? false),
            title: Text(
              t.automodeAutoStart,
              style: const TextStyle(fontSize: 12.5),
            ),
            contentPadding: .zero,
            controlAffinity: .leading,
            dense: true,
          ),
          if (_problem.isNotEmpty)
            Text(
              _problem == 'project' ? t.automodeErrProject : t.automodeErrRepo,
              style: const TextStyle(fontSize: 12, color: AppColors.errInk),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: .end,
            spacing: 6,
            children: [
              _SecondaryButton(
                label: t.automodeCancel,
                onPressed: widget.onDone,
              ),
              _PrimaryButton(label: t.automodeSave, onPressed: _save),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    ),
  );
}

/// «Revisa cada 5 min · última 01:42», o «Revisando…» mientras lee.
class _PollFooter extends StatelessWidget {
  const _PollFooter({required this.polling, required this.lastPollAt});

  final bool polling;
  final DateTime? lastPollAt;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final last = lastPollAt;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      child: Text(switch ((polling, last)) {
        (true, _) => t.automodePolling,
        (false, final DateTime at) => t.automodeLastPoll(at.toClock()),
        (false, null) => t.automodeNeverPolled,
      }, style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft)),
    );
  }
}

extension on DateTime {
  String toClock() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.brass,
      foregroundColor: AppColors.onBrass,
      minimumSize: const Size(0, 30),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      textStyle: const TextStyle(fontSize: 12, fontWeight: .w600),
    ),
    child: Text(label),
  );
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.ink,
      side: const BorderSide(color: AppColors.userBubbleBorder),
      minimumSize: const Size(0, 30),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      textStyle: const TextStyle(fontSize: 12),
    ),
    child: Text(label),
  );
}
