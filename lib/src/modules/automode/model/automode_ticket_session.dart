import 'package:keel_core/modules/automode/model/automode_ticket.dart';

/// Which project session belongs to a ticket.
extension AutomodeTicketSession on AutomodeTicket {
  /// Whether [sessionRequest] is this ticket's own session request: it opens
  /// with the key, so another ticket mentioned further down does not count.
  bool isRequestedBy(String sessionRequest) => RegExp(
    '^${RegExp.escape(key)}(?![\\w-])',
  ).hasMatch(sessionRequest.trimLeft());
}
