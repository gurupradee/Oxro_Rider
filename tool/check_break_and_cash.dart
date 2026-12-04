import '../lib/data/demo_catalog.dart';
import '../lib/data/models.dart';

void check(bool condition, String name) {
  if (!condition) throw StateError('FAILED: $name');
  print('PASS: $name');
}
void main() {
  final booking = ShiftBooking(shiftSlots.firstWhere((s) => s.id == 'lunch-v2'), '2026-11-26');
  final start = booking.startsAt;
  final pausedAt = start.add(const Duration(minutes: 30));
  final now = pausedAt.add(const Duration(minutes: 10));
  final offer = DeliveryOffer(demoOffers(0).first, start, booking.endsAt);
  PartnerSnapshot state({DutySession? session, bool paused = false, WalletLedger wallet = const WalletLedger()}) => PartnerSnapshot(
    signedIn: true, nightMode: false, notificationsRead: false, account: demoBank,
    bookings: [booking], offers: [offer], receipts: [], pastEarnings: [], withdrawals: [], credits: [],
    lunchBonusClaimed: false, insuranceSubmitted: false, emergencyContact: '', emergencyPhone: '',
    session: session, breakStartedAt: paused ? pausedAt : null, breakBookingId: paused ? booking.id : null,
    recordedOnlineTime: {booking.id: const Duration(minutes: 30)}, wallet: wallet,
  );
  final paused = state(paused: true);
  check(paused.onBreakAt(now) && !paused.onlineAt(now), 'Paused availability');
  check(paused.visibleOffers(now).isEmpty, 'No offers during break');
  check(paused.breakElapsedAt(now) == const Duration(minutes: 10), 'Break clock');
  check(paused.onlineTimeFor(booking, now) == const Duration(minutes: 30), 'Break excluded from attendance');
  check(!paused.onBreakAt(booking.endsAt), 'Break ends with slot');
  final resumed = state(session: DutySession(booking, now, booking.endsAt));
  check(resumed.onlineAt(now) && !resumed.onBreakAt(now), 'Resume same booking');
  check(resumed.onlineTimeFor(booking, now.add(const Duration(minutes: 5))) == const Duration(minutes: 35), 'Resume adds only online time');
  final wallet = WalletLedger(cashEntries: [CashLedgerEntry('ORDER-1', CashEntryKind.collected, 900, start), CashLedgerEntry('DEP-1', CashEntryKind.deposit, 400, now)]);
  final cash = state(wallet: wallet);
  check(cash.walletBalances().cashOwed == 500, 'Partial deposit reduces COD outstanding');
  check(cash.codHeadroomFor(cash.walletBalances()) == 1000, 'COD limit headroom restored');
  final settlement = wallet.balances(300);
  check(settlement.cashOffset == 300 && settlement.cashCarried == 200 && settlement.payout == 0, 'Weekly COD offset and carry');
}
