import 'demo_catalog.dart';
import 'models.dart';

/// Decodes the server's JSON snapshot into the same [PartnerSnapshot] the demo
/// repository builds locally. Keeping this codec separate means screens and
/// [PartnerController] do not need to know where the state came from.
PartnerSnapshot decodeSnapshot(
  Map<String, dynamic> data, {
  DateTime Function()? clock,
  CityTier cityTier = demoCityTier,
  int cashCap = 1500,
}) {
  final now = clock ?? DateTime.now;
  final seedAt = _date(data['seed_at']) ?? now();
  final account = data['bank'] as Map<String, dynamic>?;
  final session = data['session'] as Map<String, dynamic>?;
  final job = data['active'] as Map<String, dynamic>?;
  final chat = job?['chat'] as Map<String, dynamic>? ?? const {};
  final queueAt = _date(data['queue_at']);
  final declined = _strings(data, 'dismissed');
  final bookings = _strings(data, 'booking_ids').map(_booking).toList();
  final savedCashCap = data['wallet_cash_cap'] as int?;
  final claimedAt = _date(data['bonus_claimed_at']);
  final setup = RiderSetup.fromJson(
    data['rider_setup'] as Map<String, dynamic>? ?? {},
  );

  // The bundled catalog is still the offer source until dispatch is ported.
  final showOffers = queueAt != null;
  final catalogOffers = showOffers
      ? demoOffers(data['queue_round'] as int? ?? 0, cityTier: cityTier)
      : <DeliveryOrder>[];

  return PartnerSnapshot(
    signedIn: data['signed_in'] == true,
    riderSetup: setup,
    nightMode: data['night_mode'] == true,
    notificationsRead: data['notifications_read'] == true,
    readNotificationIds: _strings(data, 'read_notification_ids').toSet(),
    insuranceSubmitted: data['insurance_submitted'] == true,
    emergencyContact: data['emergency_name'] as String? ?? '',
    emergencyPhone: data['emergency_phone'] as String? ?? '',
    account: account == null
        ? demoBank
        : PayoutAccount(
            bank: account['bank'] as String,
            lastFour: account['last_four'] as String,
            ifsc: account['ifsc'] as String,
            upi: account['upi'] as String,
            holder: account['holder'] as String,
          ),
    bankChangeRequests: _rows(data, 'bank_change_requests')
        .map(BankChangeRequest.fromJson)
        .toList(),
    bookings: bookings,
    wallet: WalletLedger(
      cashCap: savedCashCap != null && savedCashCap >= 0 ? savedCashCap : cashCap,
      cashEntries: _rows(data, 'wallet_cash_entries')
          .map(CashLedgerEntry.fromJson)
          .toList(),
      adjustments: _rows(data, 'wallet_adjustments')
          .map(WalletAdjustment.fromJson)
          .toList(),
      settlements: _rows(data, 'wallet_settlements')
          .map(WeeklySettlement.fromJson)
          .toList(),
      closedThrough:
          _date(data['wallet_closed_through']) ?? walletWeekStart(seedAt),
    ),
    incentiveSessions: _rows(data, 'incentive_sessions')
        .map(IncentiveSession.fromJson)
        .toList(),
    incentiveCancellations: _strings(data, 'incentive_cancellations'),
    incentiveRejections:
        _strings(data, 'incentive_rejections').map(DateTime.parse).toList(),
    recordedOnlineTime: {
      for (final entry
          in (data['shift_online_microseconds'] as Map<String, dynamic>? ?? {})
              .entries)
        entry.key: Duration(microseconds: entry.value as int),
    },
    deliverySupportRequests: _rows(data, 'delivery_support_requests')
        .map(DeliverySupportRequest.fromJson)
        .toList(),
    cancelledDeliveries: _rows(data, 'cancelled_deliveries')
        .reversed
        .map(CancelledDelivery.fromJson)
        .toList(),
    emergencyContactConfigured:
        (data['emergency_phone'] as String? ?? '').trim().isNotEmpty,
    session: _dutySession(session, bookings),
    active: job == null
        ? null
        : ActiveDelivery(
            _savedOrder(job),
            DeliveryStage.values.byName(job['stage'] as String),
            restaurantArrivedAt: _date(job['restaurant_arrived_at']),
            pickedUpAt: _date(job['picked_up_at']),
            customerWaitStartedAt: _date(job['customer_wait_started_at']),
            returnReason: job['return_reason'] as String?,
            verified: job['verified'] == true,
            payment: job['payment'] == null
                ? null
                : PaymentMode.values.byName(job['payment'] as String),
            chatHistory: {
              for (final recipient in DeliveryChatRecipient.values)
                if (chat[recipient.name] case final List<dynamic> messages)
                  recipient: [
                    for (final message in messages)
                      DeliveryChatMessage.fromJson(
                        message as Map<String, dynamic>,
                      ),
                  ],
            },
          ),
    offers: [
      if (queueAt != null)
        for (final (index, order) in catalogOffers.indexed)
          if (!declined.contains(order.id))
            DeliveryOffer(
              order,
              queueAt.add(Duration(seconds: index * 5)),
              queueAt.add(Duration(seconds: 60 + index * 5)),
            ),
    ],
    pastEarnings: demoPastEarnings(seedAt),
    receipts: [
      for (final row in (data['completions'] as List<dynamic>? ?? []).reversed)
        _receipt(row as Map<String, dynamic>),
      ...seedReceipts(seedAt),
    ],
    credits: [
      WalletCredit(100, seedAt, label: 'Welcome credit'),
      if (claimedAt != null)
        WalletCredit(150, claimedAt, label: 'Lunch Peak Streak'),
      for (final row in _rows(data, 'daily_bonus_credits'))
        WalletCredit(
          row['amount'] as int,
          DateTime.parse(row['at'] as String),
          label: switch (DailyBonusTier.values.byName(row['tier'] as String)) {
            DailyBonusTier.part9 || DailyBonusTier.part13 => 'Part-time incentive',
            DailyBonusTier.full23 ||
            DailyBonusTier.full31 ||
            DailyBonusTier.full35 => 'Full-time incentive',
            _ => WalletCredit.dailyBonusLabel,
          },
          dailyBonusTier: DailyBonusTier.values.byName(row['tier'] as String),
        ),
    ],
    withdrawals: [
      for (final row in (data['withdrawals'] as List<dynamic>? ?? []).reversed)
        WalletWithdrawal(
          row['amount'] as int,
          DateTime.parse(row['at'] as String),
          row['destination'] as String,
        ),
    ],
    lunchBonusClaimed: claimedAt != null,
  );
}

ShiftSlot? _slot(String id) =>
    [...shiftSlots, ...legacyShiftSlots]
        .where((slot) => slot.id == id)
        .firstOrNull ??
    ShiftSlot.customFromId(id);

ShiftBooking _booking(String id) {
  final parts = id.split('/');
  final slot = _slot(parts.last);
  if (slot == null) throw const FormatException('Invalid stored shift.');
  return ShiftBooking(slot, parts.first);
}

DutySession? _dutySession(
  Map<String, dynamic>? saved,
  List<ShiftBooking> bookings,
) {
  if (saved == null) return null;
  final startedAt = DateTime.parse(saved['start'] as String);
  final savedEnd = DateTime.parse(saved['end'] as String);
  for (final booking in bookings) {
    if (booking.id == saved['booking'] && booking.isOpenAt(startedAt)) {
      final slotEnd = booking.endsAt;
      final end = savedEnd.isBefore(slotEnd) ? savedEnd : slotEnd;
      return DutySession(booking, startedAt, end);
    }
  }
  return null;
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

List<String> _strings(Map<String, dynamic> data, String key) =>
    (data[key] as List<dynamic>? ?? []).cast<String>();

List<Map<String, dynamic>> _rows(Map<String, dynamic> data, String key) =>
    (data[key] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();

DeliveryOrder _savedOrder(Map<String, dynamic> row) {
  final order = restoreDemoOrder(
    row['order_id'] as String,
    riderPay: switch (row['rider_pay']) {
      final Map<String, dynamic> pay => OrderPay.fromJson(pay),
      _ => null,
    },
  );
  final bill = switch (row['bill']) {
    final Map<String, dynamic> saved => OrderBill.fromJson(saved),
    _ => OrderBill(
        itemTotalPaise: order.itemTotal * 100,
        totalRupees: order.itemTotal,
      ),
  };
  return order.copyWith(bill: bill);
}

OrderReceipt _receipt(Map<String, dynamic> row) {
  final order = _savedOrder(row);
  return OrderReceipt(
    id: order.id,
    restaurant: order.restaurant,
    customer: order.customer,
    payout: order.payout,
    extra: order.surge,
    distance: order.totalKm,
    rating: '5.0',
    completedAt: DateTime.parse(row['at'] as String).toLocal(),
    payment: PaymentMode.values.byName(row['payment'] as String),
    order: order,
  );
}
