import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/data/models.dart';
import 'package:oxro_partner/data/weekly_statement_pdf.dart';
import 'package:oxro_partner/features/order_history.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime.utc(2026, 11, 27, 12);
  OrderReceipt receipt(String id, String restaurant, PaymentMode mode) => OrderReceipt(
    id: id, restaurant: restaurant, customer: '', payout: 33, distance: 3,
    rating: '', completedAt: now, payment: mode,
  );
  final state = PartnerSnapshot(signedIn: true, nightMode: false, notificationsRead: false,
    account: const PayoutAccount(bank: '', lastFour: '', ifsc: '', upi: '', holder: ''),
    bookings: const [], offers: const [], receipts: [receipt('A1', 'Restaurant Alpha', PaymentMode.prepaid), receipt('B2', 'Restaurant Beta', PaymentMode.upi)],
    pastEarnings: const [], withdrawals: const [], credits: const [], lunchBonusClaimed: false,
    insuranceSubmitted: false, emergencyContact: '', emergencyPhone: '',
    cancelledDeliveries: [CancelledDelivery('C3', 'Restaurant Gamma', 'Customer not responding', now, true)],
  );
  testWidgets('COD includes UPI on delivery and excludes prepaid and returned orders', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: OrderHistory(snapshot: state, now: now)))));
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'COD'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'COD'));
    await tester.pumpAndSettle();
    expect(find.text('Restaurant Beta'), findsOneWidget);
    expect(find.text('Restaurant Alpha'), findsNothing);
    expect(find.text('Restaurant Gamma'), findsNothing);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'no-match');
    await tester.pumpAndSettle();
    expect(find.text('No matching orders'), findsOneWidget);
  });
  test('PDF generated from saved pending settlement with deductions', () async {
    final record = WeeklySettlement(cutoff: now, amounts: const SettlementAmounts(4250, 850, 100), destination: 'Demo Bank •••• 1234', status: PayoutStatus.pending,
      earningsLines: [SettlementEarningLine('Delivery pay', 4250, orderId: 'A1', at: now)]);
    expect(record.amounts.payout, 3300);
    final bytes = await buildWeeklyStatementPdf(record);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
