import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket_group.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_tickets_state.dart';
import 'package:keel_ui/src/modules/keel_tickets/ui/keel_tickets_presentation.dart';
import 'package:keel_ui/src/modules/keel_tickets/ui/widget/keel_ticket_destination_dialog.dart';
import 'package:keel_ui/src/modules/keel_tickets/viewmodel/keel_tickets_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// «Por hacer»: the tickets waiting in keel-api, by project, to launch on
/// the node the person picks for Keel AI or to skip.
class KeelTicketsView extends StatefulWidget {
  const KeelTicketsView({super.key});

  @override
  State<KeelTicketsView> createState() => _KeelTicketsViewState();
}

class _KeelTicketsViewState extends State<KeelTicketsView> {
  @override
  void initState() {
    super.initState();
    KeelTicketsService.instance.notifier.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<KeelTicketsViewModel, KeelTicketsState>(
      viewmodel: KeelTicketsService.instance.notifier,
      build: (state, viewmodel, keep) => Column(
        crossAxisAlignment: .stretch,
        children: [
          KeelTabToolbar(
            onRefresh: viewmodel.refresh,
            leading: [
              CatalogFilterChip(
                label: t.keelApiFilterAll,
                selected: state.project == null,
                onTap: () => viewmodel.filterBy(null),
              ),
              ...state.projects.map(
                (project) => CatalogFilterChip(
                  label: project,
                  selected: state.project == project,
                  onTap: () => viewmodel.filterBy(project),
                ),
              ),
            ],
          ),
          KeelLoadingBar(loading: state.loading),
          Expanded(child: _TicketsBody(state: state)),
        ],
      ),
    );
  }
}

class _TicketsBody extends StatelessWidget {
  const _TicketsBody({required this.state});

  final KeelTicketsState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final now = DateTime.now();
    return switch (state.isSignedIn) {
      false => const KeelSignInFirst(),
      true => CatalogListBody(
        children: [
          if (state.failure case final failure?)
            KeelFailureText(failure: failure),
          if (state.isEmpty) KeelEmptyText(text: t.keelTicketsEmpty),
          ...state.groups.map(
            (group) => _TicketGroupView(group: group, state: state, now: now),
          ),
        ],
      ),
    };
  }
}

/// One project's tickets under its name.
class _TicketGroupView extends StatelessWidget {
  const _TicketGroupView({
    required this.group,
    required this.state,
    required this.now,
  });

  final KeelTicketGroup group;
  final KeelTicketsState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      KeelSectionTitle(text: group.title(AppLocalizations.of(context))),
      ...group.tickets.map(
        (ticket) => _TicketRow(ticket: ticket, state: state, now: now),
      ),
    ],
  );
}

/// A ticket in one line: title, source and date; opened, its description
/// and the note sent with its launch.
class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.ticket,
    required this.state,
    required this.now,
  });

  final KeelTicket ticket;
  final KeelTicketsState state;
  final DateTime now;

  KeelTicketsViewModel get _viewmodel => KeelTicketsService.instance.notifier;

  Future<void> _skip(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.keelTicketsSkipTitle,
      body: ticket.title,
      confirmLabel: t.keelTicketsSkip,
      destructive: true,
    );
    if (confirmed) await _viewmodel.skip(ticket.id);
  }

  /// Nothing starts until the person picks where it runs.
  Future<void> _launch(BuildContext context) async {
    final nodeId = await chooseTicketDestination(context);
    if (nodeId case final chosen?) await _viewmodel.launch(ticket.id, chosen);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final pending = ticket.isPending;
    return CatalogRow(
      listKey: KeelTicketsList.key,
      id: ticket.id,
      name: ticket.title,
      meta: TextSpan(text: ticket.detailLine(t, now)),
      leading: CatalogStatusDot(tone: ticket.tone),
      tag: switch (pending) {
        true => null,
        false => CatalogPill(label: ticket.status.label(t), tone: ticket.tone),
      },
      actions: [
        if (pending) ...[
          CatalogTextAction(
            label: t.keelTicketsLaunch,
            primary: true,
            onPressed: switch (state.isWorking(ticket.id)) {
              true => null,
              false => () => _launch(context),
            },
          ),
          CatalogIconAction(
            icon: Icons.block,
            tooltip: t.keelTicketsSkip,
            danger: true,
            onPressed: switch (state.isWorking(ticket.id)) {
              true => null,
              false => () => _skip(context),
            },
          ),
        ],
      ],
      body: _TicketBody(ticket: ticket, withNote: pending),
    );
  }
}

/// The description, and the note the launch sends along.
class _TicketBody extends StatelessWidget {
  const _TicketBody({required this.ticket, required this.withNote});

  final KeelTicket ticket;
  final bool withNote;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 8,
    children: [
      CatalogDescription(
        ticket.description ?? AppLocalizations.of(context).keelTicketsNoDescription,
      ),
      if (withNote) _TicketNoteField(ticketId: ticket.id),
    ],
  );
}

class _TicketNoteField extends StatefulWidget {
  const _TicketNoteField({required this.ticketId});

  final String ticketId;

  @override
  State<_TicketNoteField> createState() => _TicketNoteFieldState();
}

class _TicketNoteFieldState extends State<_TicketNoteField> {
  late final TextEditingController _note = TextEditingController(
    text: KeelTicketsService.instance.notifier.noteOf(widget.ticketId),
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsTextField(
      controller: _note,
      label: t.keelTicketsNoteLabel,
      hint: t.keelTicketsNoteHint,
      minLines: 2,
      maxLines: 4,
      onChanged: (note) =>
          KeelTicketsService.instance.notifier.editNote(widget.ticketId, note),
    );
  }
}
