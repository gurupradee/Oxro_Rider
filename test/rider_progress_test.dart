import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/data/models.dart';
import 'package:oxro_partner/data/rider_progress.dart';

PartnerSnapshot sample({List<OrderReceipt> receipts = const [],
    List<CancelledDelivery> cancelled = const [], List<IncentiveSession> sessions = const []}) => PartnerSnapshot(
  signedIn: true, nightMode: false, notificationsRead: false,
  account: const PayoutAccount(bank: '', lastFour: '', ifsc: '', upi: '', holder: ''),
  bookings: const [], offers: const [], receipts: receipts, pastEarnings: const [],
  withdrawals: const [], credits: const [], lunchBonusClaimed: false,
  insuranceSubmitted: false, emergencyContact: '', emergencyPhone: '',
  cancelledDeliveries: cancelled, incentiveSessions: sessions,
);
OrderReceipt receipt(String id, DateTime at, {bool isSample = false}) => OrderReceipt(
  id: id, restaurant: '', customer: '', payout: 25, distance: 2,
  rating: '5.0', completedAt: at, payment: PaymentMode.prepaid, isSample: isSample,
);
void main() {
  final now = DateTime.utc(2026, 11, 27, 12);
  test('Excludes samples, future receipts, duplicates and out of period data', () {
    final p = RiderProgress(sample(receipts: [receipt('A', now), receipt('A', now),
      receipt('S', now, isSample: true), receipt('F', now.add(const Duration(days: 1))),
      receipt('O', now.subtract(const Duration(days: 8)))],
      cancelled: [CancelledDelivery('B', '', '', now, false)]), now, days: 7);
    expect(p.completed, 1); expect(p.cancelled, 1); expect(p.completionRate, .5);
    expect(p.distance, 2);
  });
  test('Online time merges overlapping sessions and excludes gaps', () {
    final p = RiderProgress(sample(sessions: [
      IncentiveSession(now.subtract(const Duration(hours: 4)), now.subtract(const Duration(hours: 3))),
      IncentiveSession(now.subtract(const Duration(hours: 4)), now.subtract(const Duration(hours: 2))),
      IncentiveSession(now.subtract(const Duration(hours: 1)), now),
    ]), now);
    expect(p.online, const Duration(hours: 3));
    expect(p.completionRate, isNull);
  });
  test('Level thresholds and final tier', () {
    expect(RiderLevel.forCount(49).name, 'Bronze');
    expect(RiderLevel.forCount(50).name, 'Silver');
    expect(RiderLevel.forCount(150).name, 'Gold');
    expect(RiderLevel.forCount(500).name, 'Platinum');
    expect(RiderLevel.nextFor(500), isNull);
  });
}
