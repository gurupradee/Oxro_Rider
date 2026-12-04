import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/data/demo_catalog.dart';
import 'package:oxro_partner/data/models.dart';
import 'package:oxro_partner/data/server_snapshot.dart';

void main() {
  test('decodes the Express session blob into PartnerSnapshot models', () {
    final blob = <String, dynamic>{
      'signed_in': true,
      'seed_at': '2026-12-04T10:00:00.000Z',
      'queue_at': '2026-12-04T10:05:00.000Z',
      'booking_ids': ['2026-12-04/lunch-v2'],
      'dismissed': [],
      'wallet_cash_entries': <dynamic>[],
      'wallet_adjustments': <dynamic>[],
      'wallet_settlements': <dynamic>[],
      'wallet_closed_through': '2026-12-01T00:00:00.000Z',
      'incentive_sessions': <dynamic>[],
      'incentive_cancellations': <dynamic>[],
      'incentive_rejections': <dynamic>[],
      'read_notification_ids': <dynamic>[],
      'bank_change_requests': <dynamic>[],
      'delivery_support_requests': <dynamic>[],
      'cancelled_deliveries': <dynamic>[],
      'completions': <dynamic>[],
      'withdrawals': <dynamic>[],
      'daily_bonus_credits': <dynamic>[],
      'rider_setup': {'phone': '9845021904'},
      'session': {
        'booking': '2026-12-04/lunch-v2',
        'start': DateTime(2026, 12, 4, 12, 30).toUtc().toIso8601String(),
        'end': DateTime(2026, 12, 5).toUtc().toIso8601String(),
      },
      'active': {
        'order_id': 'ZMT-4821',
        'stage': 'toPickup',
        'verified': false,
        'chat': {
          'customer': [
            {'text': 'I am near the gate', 'from_rider': false},
          ],
        },
      },
    };

    final snapshot = decodeSnapshot(
      blob,
      clock: () => DateTime(2026, 12, 4, 13, 0),
    );

    expect(snapshot.signedIn, isTrue);
    expect(snapshot.bookings, hasLength(1));
    expect(snapshot.session, isNotNull);
    expect(snapshot.active?.order.id, 'ZMT-4821');
    expect(snapshot.active?.stage, DeliveryStage.toPickup);
    expect(
      snapshot.active?.chatHistory[DeliveryChatRecipient.customer]?.single.text,
      'I am near the gate',
    );
    expect(snapshot.account.bank, demoBank.bank);
    expect(snapshot.offers, isNotEmpty);
  });
}
