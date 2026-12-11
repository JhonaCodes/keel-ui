/// How «Por hacer» reads: a ticket's line, its group's title and what the
/// launch button says.
library;

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket_group.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_tickets_state.dart';

/// The key of «Por hacer» in `CatalogListService`: it remembers which row
/// is open.
abstract final class KeelTicketsList {
  static const key = 'keel-tickets';
}

extension KeelTicketText on KeelTicket {
  /// `AM-12 · Keel · 10/12 18:42`, and the task's status once launched.
  String detailLine(AppLocalizations t, DateTime now) => <String?>[
    KeelTicketText._blankToNull(ticketId),
    KeelTicketText._blankToNull(sourceName) ??
        KeelTicketText._blankToNull(source),
    updatedAt?.stamp(now),
    task?.status.label(t),
    task?.step,
  ].whereType<String>().join(' · ');

  CatalogTone get tone => switch (status) {
    KeelTicketStatus.discovered => CatalogTone.neutral,
    KeelTicketStatus.queued => CatalogTone.brass,
    KeelTicketStatus.done => CatalogTone.green,
    KeelTicketStatus.skipped => CatalogTone.faint,
  };

  static String? _blankToNull(String text) => switch (text.trim()) {
    '' => null,
    final value => value,
  };
}

extension KeelTicketStatusText on KeelTicketStatus {
  String label(AppLocalizations t) => switch (this) {
    KeelTicketStatus.discovered => t.keelTicketsStatusDiscovered,
    KeelTicketStatus.queued => t.keelTicketsStatusQueued,
    KeelTicketStatus.done => t.keelTicketsStatusDone,
    KeelTicketStatus.skipped => t.keelTicketsStatusSkipped,
  };
}

extension KeelTicketGroupText on KeelTicketGroup {
  String title(AppLocalizations t) => switch (project) {
    '' => t.keelTicketsNoProject,
    final name => name,
  };
}

extension KeelTicketsStateText on KeelTicketsState {
  /// «Lanzar», or why this PC cannot launch now.
  String launchLabel(AppLocalizations t) => switch (canLaunch) {
    true => t.keelTicketsLaunch,
    false => t.keelTicketsNodeOffline,
  };
}
