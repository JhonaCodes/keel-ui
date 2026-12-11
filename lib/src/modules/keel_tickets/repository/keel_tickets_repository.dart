/// `/v1/keel-bot/tickets`, with the person's session: the tickets waiting,
/// launching one and skipping one. A node's `knt_` token is refused with
/// 403 on all three.
library;

import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket_launch.dart';

class KeelTicketsRepository {
  const KeelTicketsRepository();

  /// keel-api's largest page.
  static const int pageSize = 500;

  KeelApiClient get _client => KeelApiService.client.notifier;

  /// The `discovered` tickets, newest first; only [project]'s when given.
  Future<Result<List<KeelTicket>, KeelApiFailure>> pending({
    String? project,
  }) async => (await _client.getList(
    KeelApiPaths.tickets,
    query: <String, Object?>{
      'status': KeelTicketStatus.discovered.wireValue,
      'project': project,
      'limit': pageSize,
    },
  )).map((rows) => rows.map(KeelTicket.fromJson).toList(growable: false));

  /// Launches ticket [id]: keel-api creates its `process_ticket` task and
  /// answers the ticket, now `queued`, with it.
  Future<Result<KeelTicket, KeelApiFailure>> queue(
    String id,
    KeelTicketLaunch launch,
  ) async => (await _client.postObject(
    KeelApiPaths.ticketQueue(id),
    body: launch.toJson(),
  )).map(KeelTicket.fromJson);

  /// Skips ticket [id]; its task, if still open, is cancelled.
  Future<Result<KeelTicket, KeelApiFailure>> skip(String id) async =>
      (await _client.postObject(
        KeelApiPaths.ticketSkip(id),
      )).map(KeelTicket.fromJson);
}
