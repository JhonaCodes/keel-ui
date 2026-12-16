import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_ui/src/modules/automode/model/automode_ticket_session.dart';

void main() {
  AutomodeTicket ticket(String key) => AutomodeTicket(
    id: 'watcher:$key',
    watcherId: 'watcher',
    source: TicketSource.linear,
    key: key,
    title: 'Title',
    url: 'https://linear.app/nuimarkets/issue/$key',
    detectedAt: DateTime(2026, 12, 16),
  );

  group('a session request belongs to the ticket it opens with', () {
    test('the request Automode writes for the ticket', () {
      expect(
        ticket('CON-2810').isRequestedBy(
          'CON-2810 — Searching the con-app Orders list shows "No results"',
        ),
        isTrue,
      );
    });

    test('a reopened ticket whose request adds a note after the key', () {
      expect(
        ticket('CON-2801').isRequestedBy(
          'CON-2801 (REABIERTO) — con-app debe mostrar SOLO los totales',
        ),
        isTrue,
      );
    });

    test('another ticket mentioned further down the request', () {
      expect(
        ticket('CON-2803').isRequestedBy(
          'CON-2801 (REABIERTO) — totals.\n'
          'Master trae #805 (CON-2803: «do not save the first order»).',
        ),
        isFalse,
      );
    });

    test('a longer key that starts with the same characters', () {
      expect(
        ticket('CON-2801').isRequestedBy('CON-28010 — Another ticket'),
        isFalse,
      );
    });
  });
}
