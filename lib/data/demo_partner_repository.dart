import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_catalog.dart';
import 'delivery_zones.dart';
import 'models.dart';
import 'partner_repository.dart';

class DemoPartnerRepository implements PartnerRepository {
  DemoPartnerRepository({
    SharedPreferencesAsync? preferences,
    DateTime Function()? clock,
    int cashCap = 1500,
    CityTier cityTier = demoCityTier,
  }) : _preferences = preferences ?? SharedPreferencesAsync(),
       _clock = clock ?? DateTime.now,
       _cashCap = cashCap,
       _cityTier = cityTier {
    if (cashCap < 0) throw ArgumentError.value(cashCap, 'cashCap');
  }

  static const _key = 'oxro_partner.frontend_demo.v1';
  static const _onlineTimeKey = 'shift_online_microseconds';
  static const _supportRequestsKey = 'delivery_support_requests';
  static const _dailyBonusCreditsKey = 'daily_bonus_credits';
  final SharedPreferencesAsync _preferences;
  final DateTime Function() _clock;
  final int _cashCap;
  final CityTier _cityTier;
  Future<void> _pendingWrite = Future<void>.value();
  Map<String, dynamic>? _data;

  ShiftSlot? _slot(String id) =>
      [...shiftSlots, ...legacyShiftSlots].where((slot) => slot.id == id).firstOrNull ??
      ShiftSlot.customFromId(id);

  ShiftBooking _booking(String id) {
    final parts = id.split('/');
    final slot = _slot(parts.last);
    if (slot == null) throw const FormatException('Invalid stored shift.');
    return ShiftBooking(slot, parts.first);
  }

  Map<String, dynamic> _initial(DateTime now) {
    return {
      'signed_in': false,
      'seed_at': now.toUtc().toIso8601String(),
      // New demo installs start offline. A rider must book a slot first.
      'duty_onboarding_v2': true,
      'booking_ids': <String>[],
      'incentive_next_day': dayKey(walletDay(now)),
      'dismissed': <String>[],
      'wallet_cash_entries': <Map<String, Object>>[],
      'wallet_closed_through': walletWeekStart(now).toIso8601String(),
    };
  }

  List<String> _strings(Map<String, dynamic> data, String key) =>
      (data[key] as List<dynamic>? ?? []).cast<String>();

  DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;

  List<Map<String, dynamic>> _rows(Map<String, dynamic> data, String key) =>
      (data[key] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();

  DutySession? _dutySession(
    Map<String, dynamic>? saved,
    List<ShiftBooking> bookings,
  ) {
    if (saved == null) return null;
    final startedAt = DateTime.parse(saved['start'] as String);
    final savedEnd = DateTime.parse(saved['end'] as String);
    for (final booking in bookings) {
      if (booking.id == saved['booking'] && booking.isOpenAt(startedAt)) {
        // Existing demo sessions could extend past the booked shift.
        final slotEnd = booking.endsAt;
        final end = savedEnd.isBefore(slotEnd) ? savedEnd : slotEnd;
        return DutySession(booking, startedAt, end);
      }
    }
    return null;
  }

  PartnerSnapshot _snapshot(Map<String, dynamic> data) {
    final seedAt = _date(data['seed_at']) ?? _clock();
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
    // The existing test fixture catalogue is exclusively Namakkal town.
    // Never invent offers for the other selectable demo zones.
    final showDemoOffers = !setup.complete || setup.deliveryZones.any((zone) => zone.id == 'Namakkal/Namakkal');
    final offers = showDemoOffers
        ? demoOffers(data['queue_round'] as int? ?? 0, cityTier: _cityTier)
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
      bankChangeRequests: _rows(data, 'bank_change_requests').map(BankChangeRequest.fromJson).toList(),
      bookings: bookings,
      wallet: WalletLedger(
        cashCap: savedCashCap != null && savedCashCap >= 0
            ? savedCashCap
            : _cashCap,
        cashEntries: _rows(
          data,
          'wallet_cash_entries',
        ).map(CashLedgerEntry.fromJson).toList(),
        adjustments: _rows(
          data,
          'wallet_adjustments',
        ).map(WalletAdjustment.fromJson).toList(),
        settlements: _rows(
          data,
          'wallet_settlements',
        ).map(WeeklySettlement.fromJson).toList(),
        closedThrough:
            _date(data['wallet_closed_through']) ?? walletWeekStart(seedAt),
      ),
      incentiveSessions: _rows(data, 'incentive_sessions').map(IncentiveSession.fromJson).toList(),
      incentiveCancellations: _strings(data, 'incentive_cancellations'),
      incentiveRejections: _strings(data, 'incentive_rejections').map(DateTime.parse).toList(),
      recordedOnlineTime: {
        for (final entry
            in (data[_onlineTimeKey] as Map<String, dynamic>? ?? {}).entries)
          entry.key: Duration(microseconds: entry.value as int),
      },
      deliverySupportRequests: _rows(
        data,
        _supportRequestsKey,
      ).map(DeliverySupportRequest.fromJson).toList(),
      cancelledDeliveries: _rows(data, 'cancelled_deliveries').reversed.map(CancelledDelivery.fromJson).toList(),
      emergencyContactConfigured: (data['emergency_phone'] as String? ?? '').trim().isNotEmpty,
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
          for (final (index, order) in offers.indexed)
            if (!declined.contains(order.id))
              DeliveryOffer(
                order,
                queueAt.add(Duration(seconds: index * 5)),
                queueAt.add(Duration(seconds: 60 + index * 5)),
              ),
      ],
      pastEarnings: demoPastEarnings(seedAt),
      receipts: [
        for (final row
            in (data['completions'] as List<dynamic>? ?? []).reversed)
          _receipt(row as Map<String, dynamic>),
        ...seedReceipts(seedAt),
      ],
      credits: [
        WalletCredit(100, seedAt, label: 'Welcome credit'),
        if (claimedAt != null)
          WalletCredit(150, claimedAt, label: 'Lunch Peak Streak'),
        for (final row in _rows(data, _dailyBonusCreditsKey))
          WalletCredit(
            row['amount'] as int,
            DateTime.parse(row['at'] as String),
            label: switch (DailyBonusTier.values.byName(row['tier'] as String)) {
              DailyBonusTier.part9 || DailyBonusTier.part13 => 'Part-time incentive',
              DailyBonusTier.full23 || DailyBonusTier.full31 || DailyBonusTier.full35 => 'Full-time incentive',
              _ => WalletCredit.dailyBonusLabel,
            },
            dailyBonusTier: DailyBonusTier.values.byName(row['tier'] as String),
          ),
      ],
      withdrawals: [
        for (final row
            in (data['withdrawals'] as List<dynamic>? ?? []).reversed)
          WalletWithdrawal(
            row['amount'] as int,
            DateTime.parse(row['at'] as String),
            row['destination'] as String,
          ),
      ],
      lunchBonusClaimed: claimedAt != null,
    );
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
      // Older orders were quoted and collected at the item total.
      _ => OrderBill(
        itemTotalPaise: order.itemTotal * 100,
        totalRupees: order.itemTotal,
      ),
    };
    return order.copyWith(bill: bill);
  }

  Future<PartnerSnapshot> _save(Map<String, dynamic> next) async {
    final snapshot = _snapshot(next);
    await _preferences.setString(_key, jsonEncode(next));
    _data = next;
    return snapshot;
  }

  Future<PartnerSnapshot> _serialize(
    Future<PartnerSnapshot> Function() action,
  ) {
    final result = _pendingWrite.then((_) => action());
    _pendingWrite = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  @override
  Future<PartnerSnapshot> load() => _serialize(() async {
    final saved = await _preferences.getString(_key);
    final now = _clock();
    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as Map<String, dynamic>;
        var changed = _migrateCashEntries(decoded, now);
        // Old break sessions already saved their worked time before going off duty.
        if (decoded.containsKey('break_started_at') ||
            decoded.containsKey('break_booking_id')) {
          decoded.remove('break_started_at');
          decoded.remove('break_booking_id');
          changed = true;
        }
        // Earlier demo versions pre-booked two shifts and began online.
        // Migrate once so updated installs also start offline and must book.
        // Keep an in-progress delivery intact until it is completed.
        if (decoded['duty_onboarding_v2'] != true) {
          decoded['duty_onboarding_v2'] = true;
          if (decoded['active'] == null) {
            decoded.remove('session');
            decoded.remove('queue_at');
            decoded['booking_ids'] = <String>[];
          }
          changed = true;
        }
        final active = decoded['active'] as Map<String, dynamic>?;
        // Old active pickups have no arrival time; begin timing at migration, not a guessed earlier time.
        if (active != null && active['stage'] == DeliveryStage.atPickup.name && active['restaurant_arrived_at'] == null) {
          active['restaurant_arrived_at'] = now.toUtc().toIso8601String();
          changed = true;
        }
        final bonusesAdded = _settleIncentives(decoded, now);
        final closed = _closeElapsedWeeks(decoded, now);
        final snapshot = _snapshot(decoded);
        if (closed || changed || bonusesAdded) return await _save(decoded);
        _data = decoded;
        return snapshot;
      } on FormatException {
        // Reset unreadable demo data.
      } on TypeError {
        // Reset unreadable demo data.
      } on StateError {
        // A stored catalog reference may have been removed.
      } on ArgumentError {
        // A stored enum value may have been removed.
      }
    }
    return _save(_initial(now));
  });

  Future<PartnerSnapshot> _change(
    void Function(
      Map<String, dynamic> draft,
      PartnerSnapshot current,
      DateTime now,
    )
    change,
  ) => _serialize(() async {
    final stored = _data;
    if (stored == null) throw const PartnerIssue('Open the demo first.');
    final draft = Map<String, dynamic>.from(stored);
    final now = _clock();
    _settleIncentives(draft, now);
    _closeElapsedWeeks(draft, now);
    change(draft, _snapshot(draft), now);
    return _save(draft);
  });

  bool _migrateCashEntries(Map<String, dynamic> data, DateTime now) {
    if (data.containsKey('wallet_cash_entries')) return false;
    final entries = <String, CashLedgerEntry>{};
    for (final row in _rows(data, 'completions')) {
      if (row['payment'] != PaymentMode.cash.name) continue;
      final order = _savedOrder(row);
      entries[order.id] = CashLedgerEntry(
        order.id,
        CashEntryKind.collected,
        order.total,
        DateTime.parse(row['at'] as String),
      );
    }
    final active = data['active'] as Map<String, dynamic>?;
    if (active?['payment'] == PaymentMode.cash.name) {
      final order = _savedOrder(active!);
      entries.putIfAbsent(
        order.id,
        () => CashLedgerEntry(
          order.id,
          CashEntryKind.collected,
          order.total,
          now,
        ),
      );
    }
    data['wallet_cash_entries'] = entries.values
        .map((entry) => entry.toJson())
        .toList();
    // Legacy withdrawals were taken against the overall balance at the time.
    // Start scheduled netting from this week so earlier cycles are not repaid.
    data['wallet_closed_through'] = walletWeekStart(now).toIso8601String();
    return true;
  }

  bool _closeElapsedWeeks(Map<String, dynamic> data, DateTime now) {
    final currentWeek = walletWeekStart(now);
    final previous =
        _date(data['wallet_closed_through']) ??
        walletWeekStart(_date(data['seed_at']) ?? now);
    if (!currentWeek.isAfter(previous)) return false;
    for (
      var cutoff = previous.add(const Duration(days: 7));
      !cutoff.isAfter(currentWeek);
      cutoff = cutoff.add(const Duration(days: 7))
    ) {
      _recordSettlement(data, cutoff);
    }
    data['wallet_closed_through'] = currentWeek.toIso8601String();
    return true;
  }

  void _recordSettlement(
    Map<String, dynamic> data,
    DateTime cutoff, {
    bool demoClose = false,
  }) {
    final state = _snapshot(data);
    if (state.wallet.settlements.any(
      (entry) => entry.cutoff.isAtSameMomentAs(cutoff),
    )) {
      return;
    }
    final amounts = state.walletBalances(before: cutoff);
    if (amounts.earnings == 0 &&
        amounts.cashOwed == 0 &&
        amounts.adjustmentsOwed == 0) {
      return;
    }
    final settlement = WeeklySettlement(
      cutoff: cutoff,
      amounts: amounts,
      destination: state.account.label,
      status: amounts.payout > 0 ? PayoutStatus.pending : PayoutStatus.noPayout,
      demoClose: demoClose,
      earningsLines: _settlementEarnings(state, cutoff, amounts.earnings),
    );
    data['wallet_settlements'] = [
      ..._rows(data, 'wallet_settlements'),
      settlement.toJson(),
    ];
  }

  List<SettlementEarningLine> _settlementEarnings(
    PartnerSnapshot state,
    DateTime cutoff,
    int total,
  ) {
    final previousCutoff = state.wallet.settlements
        .map((record) => record.cutoff)
        .where((at) => at.isBefore(cutoff))
        .fold<DateTime?>(
          null,
          (latest, at) => latest == null || at.isAfter(latest) ? at : latest,
        );
    bool included(DateTime at) =>
        at.isBefore(cutoff) &&
        (previousCutoff == null || !at.isBefore(previousCutoff));

    final lines = [
      for (final receipt in state.receipts)
        if (included(receipt.completedAt))
          SettlementEarningLine(
            receipt.restaurant,
            receipt.payout,
            orderId: receipt.id,
            at: receipt.completedAt,
          ),
      for (final credit in state.credits)
        if (included(credit.at))
          SettlementEarningLine(credit.label, credit.amount, at: credit.at),
      for (final withdrawal in state.withdrawals)
        if (included(withdrawal.at))
          SettlementEarningLine(
            'Earlier wallet payout',
            -withdrawal.amount,
            at: withdrawal.at,
          ),
    ]..sort((a, b) => b.at!.compareTo(a.at!));
    final difference =
        total - lines.fold<int>(0, (sum, line) => sum + line.amount);
    return [
      ...lines,
      if (difference != 0)
        SettlementEarningLine('Prior balance adjustment', difference),
    ];
  }

  void _newQueue(Map<String, dynamic> draft, DateTime now) {
    draft['queue_round'] = (draft['queue_round'] as int? ?? 0) + 1;
    draft['queue_at'] = now.toIso8601String();
    draft['dismissed'] = <String>[];
  }

  void _finishDuty(
    Map<String, dynamic> draft,
    PartnerSnapshot current,
    DateTime now,
  ) {
    draft.remove('session');
    draft.remove('queue_at');
    final session = current.session;
    if (session == null || session.elapsedAt(now) == Duration.zero) return;
    draft['incentive_sessions'] = [
      ..._rows(draft, 'incentive_sessions'),
      IncentiveSession(session.startedAt, session.startedAt.add(session.elapsedAt(now))).toJson(),
    ];
    draft[_onlineTimeKey] = {
      for (final entry in current.recordedOnlineTime.entries)
        entry.key: entry.value.inMicroseconds,
      session.booking.id: current
          .onlineTimeFor(session.booking, now)
          .inMicroseconds,
    };
  }

  @override
  Future<PartnerSnapshot> setSignedIn(bool value) =>
      _change((next, current, now) {
        if (!value && current.active != null) {
          throw const PartnerIssue(
            'Finish your active delivery before signing out.',
          );
        }
        next['signed_in'] = value;
        if (!value) _finishDuty(next, current, now);
      });

  // This offline workspace has one rider. Store the demo login identifier
  // separately from the editable profile email. Passwords never enter this repository.
  @override
  Future<PartnerSnapshot> openDemoEmailSession(String email, {required bool register}) =>
      _change((next, current, now) {
        final normalized = email.trim().toLowerCase();
        if (normalized.length > 120 || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalized)) {
          throw const PartnerIssue('Enter a valid email address.');
        }
        final existing = next['demo_login_email'] as String?;
        final setup = current.riderSetup;
        if (register) {
          if (existing != null) {
            throw const PartnerIssue('A demo account already exists on this device. Choose Sign in.');
          }
          if (setup.step != RiderSetupStep.login || setup.phone.isNotEmpty) {
            throw const PartnerIssue('There is an existing demo rider on this device. Return to Sign in and choose Test demo app.');
          }
          next['demo_login_email'] = normalized;
          next['rider_setup'] = setup.copyWith(
            email: normalized,
            step: RiderSetupStep.language,
          ).toJson();
        } else if (existing == null) {
          throw const PartnerIssue('Create a demo account first, or choose Test demo app for the existing rider.');
        } else if (existing != normalized) {
          throw const PartnerIssue('Use the email registered for this demo rider.');
        }
        next['signed_in'] = true;
      });

  // Explicit local preview: no phone, OTP, password or fake email needed.
  // Keep the existing single-device rider and its saved onboarding progress.
  @override
  Future<PartnerSnapshot> openDemoGuestSession() => _change((next, current, now) {
    final setup = current.riderSetup;
    next['demo_guest_session'] = true;
    next['signed_in'] = true;
    if (setup.step == RiderSetupStep.login) {
      next['rider_setup'] = setup.copyWith(step: RiderSetupStep.language).toJson();
    }
  });

  @override
  Future<PartnerSnapshot> verifyDemoLogin(String phone, String otp) => _change((
    next,
    current,
    now,
  ) {
    if (!RiderSetup.validPhone(phone)) {
      throw const PartnerIssue('Enter a valid 10-digit mobile number.');
    }
    if (otp != RiderSetup.demoOtp) {
      throw const PartnerIssue('Incorrect demo OTP. Please try again.');
    }
    final setup = current.riderSetup;
    if (setup.phone.isNotEmpty && setup.phone != phone) {
      throw const PartnerIssue('Use the mobile number linked to this rider.');
    }
    next['signed_in'] = true;
    next['rider_setup'] = setup
        .copyWith(
          phone: phone,
          step: setup.step == RiderSetupStep.login
              ? RiderSetupStep.language
              : setup.step,
        )
        .toJson();
  });

  @override
  Future<PartnerSnapshot> skipDemoRiderSetup() => _change((next, current, now) {
    final setup = current.riderSetup;
    next['signed_in'] = true;
    next['rider_setup'] = setup
        .copyWith(
          step: RiderSetupStep.done,
          district: setup.district.isEmpty ? demoZone : setup.district,
          name: setup.name.trim().isEmpty ? demoRider : setup.name,
          selfie: setup.selfie.isEmpty ? RiderSetup.demoSelfie : setup.selfie,
        )
        .toJson();
  });

  @override
  Future<PartnerSnapshot> saveRiderSetup(RiderSetup setup) =>
      _change((next, current, now) {
        final saved = current.riderSetup;
        if (!current.signedIn ||
            setup.phone != saved.phone ||
            (!RiderSetup.validPhone(saved.phone) &&
                next['demo_login_email'] == null &&
                next['demo_guest_session'] != true)) {
          throw const PartnerIssue('Sign in to the demo before continuing setup.');
        }
        if (saved.complete ||
            setup.step.index > saved.step.index + 1 ||
            setup.step.index < RiderSetupStep.district.index ||
            (setup.step.index >= RiderSetupStep.profile.index &&
                !tamilNaduDistricts.contains(setup.district)) ||
            (setup.step.index >= RiderSetupStep.vehicle.index &&
                (setup.name.trim().isEmpty || setup.selfie.isEmpty)) ||
            !riderKitSizes.containsKey(setup.kitSize)) {
          throw const PartnerIssue('Complete the required setup details.');
        }
        next['rider_setup'] = setup.toJson();
      });

  @override
  Future<PartnerSnapshot> updateDeliveryZones(List<String> zoneIds) =>
      _change((next, current, now) {
        if (!current.signedIn) {
          throw const PartnerIssue('Sign in to edit delivery zones.');
        }
        if (current.active != null || current.onlineAt(now)) {
          throw const PartnerIssue('Finish your delivery and go offline before changing zones.');
        }
        if (zoneIds.any((id) => !deliveryZonesById.containsKey(id))) {
          throw const PartnerIssue('Choose zones from the available catalogue.');
        }
        next['rider_setup'] = current.riderSetup.copyWith(
          selectedZoneIds: zoneIds.toSet().toList(),
        ).toJson();
      });

  @override
  Future<PartnerSnapshot> updateRiderLanguage(RiderLanguage language) =>
      _change((next, current, now) {
        next['rider_setup'] = current.riderSetup
            .copyWith(language: language)
            .toJson();
      });

  @override
  Future<PartnerSnapshot> setDuty(bool online, {String? bookingId}) =>
      _change((next, current, now) {
        if (!online) {
          if (current.active != null) {
            throw const PartnerIssue(
              'Finish your active delivery before going offline.',
            );
          }
          _finishDuty(next, current, now);
          return;
        }
        if (current.onlineAt(now)) return;
        if (current.riderSetup.complete && current.riderSetup.deliveryZones.isEmpty) {
          throw const PartnerIssue('Select a delivery zone from Profile before going online.');
        }
        final booking = current.openBookingAt(now, bookingId: bookingId);
        if (booking == null) {
          throw const PartnerIssue('You can go online during a booked slot.');
        }
        _finishDuty(next, current, now);
        next['session'] = {
          'booking': booking.id,
          'start': now.toIso8601String(),
          'end': booking.endsAt.toIso8601String(),
        };
        if (current.active == null) _newQueue(next, now);
      });

  @override
  Future<PartnerSnapshot> updateProfile(String name, String selfie, {String? email, String? phone}) => _change((next, current, now) {
    if (name.trim().isEmpty || name.trim().length > 80) throw const PartnerIssue('Enter a valid name (1–80 characters).');
    final cleanEmail = email?.trim();
    if (cleanEmail != null && cleanEmail.isNotEmpty && (cleanEmail.length > 120 || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail))) {
      throw const PartnerIssue('Enter a valid email address.');
    }
    final setup = current.riderSetup;
    final cleanPhone = phone?.trim();
    if (!current.signedIn) throw const PartnerIssue('Sign in to edit your profile.');
    if (cleanPhone != null && !RiderSetup.validPhone(cleanPhone)) {
      throw const PartnerIssue('Enter a valid 10-digit mobile number.');
    }
    next['rider_setup'] = setup.copyWith(
      name: name.trim(), profilePhoto: selfie, email: cleanEmail,
      phone: cleanPhone,
      supportHistoryPhone: cleanPhone != null && cleanPhone != setup.phone
          ? setup.supportHistoryKey : null,
    ).toJson();
  });

  @override
  Future<PartnerSnapshot> bookSlots(String day, List<String> slotIds) => _change((next, current, now) {
    if (!List.generate(3, (index) => dayKey(calendarDay(now, index))).contains(day)) {
      throw const PartnerIssue('Choose today or one of the next two days.');
    }
    final all = [...current.bookings];
    for (final id in slotIds.toSet()) {
      final slot = shiftSlots.where((item) => item.id == id).firstOrNull;
      if (slot == null) throw const PartnerIssue('Choose a valid slot.');
      final booking = ShiftBooking(slot, day);
      if (all.any((item) => item.id == booking.id)) continue;
      if (!now.isBefore(booking.endsAt)) throw const PartnerIssue('A selected shift has ended.');
      if (all.any(booking.overlaps)) throw const PartnerIssue('Selected shifts overlap.');
      all.add(booking);
    }
    next['booking_ids'] = all.map((item) => item.id).toList();
  });

  @override
  Future<PartnerSnapshot> setBooking(
    String day,
    String slotId,
    bool booked,
  ) => _change((next, current, now) {
    final slot = _slot(slotId);
    if (slot == null) throw const PartnerIssue('Choose a valid shift.');
    final booking = ShiftBooking(slot, day);
    final id = booking.id;
    final existing = current.bookings
        .where((item) => item.id == id)
        .firstOrNull;
    if (booked &&
        existing == null &&
        slot.isCustom &&
        !slot.hasAllowedCustomDuration) {
      throw const PartnerIssue(ShiftSlot.customDurationRequirement);
    }
    if (!List.generate(
          3,
          (index) => dayKey(calendarDay(now, index)),
        ).contains(day) &&
        !(slot.isCustom && !booked && existing?.isOpenAt(now) == true)) {
      throw const PartnerIssue('Choose today or one of the next two days.');
    }
    if (booked && !now.isBefore(booking.endsAt)) {
      throw const PartnerIssue('This shift has ended. Choose another slot.');
    }
    if (booked && existing == null && current.bookings.any(booking.overlaps)) {
      throw const PartnerIssue('This shift overlaps an existing booking.');
    }
    if (!booked && current.session?.booking.id == id) {
      if (current.onlineAt(now)) {
        throw const PartnerIssue(
          'Go offline before cancelling your active shift.',
        );
      }
      _finishDuty(next, current, now);
    }
    if (!booked && existing != null) {
      next['incentive_cancellations'] = [..._strings(next, 'incentive_cancellations'), day];
    }
    final ids = _strings(next, 'booking_ids').toSet();
    booked ? ids.add(id) : ids.remove(id);
    next['booking_ids'] = ids.toList();
  });

  @override
  Future<PartnerSnapshot> refreshOffers() => _change((next, current, now) {
    if (!current.onlineAt(now) || current.active != null) {
      throw const PartnerIssue(
        'Go online and finish any active delivery first.',
      );
    }
    _newQueue(next, now);
  });

  @override
  Future<PartnerSnapshot> respondToOffer(
    String orderId, {
    required bool accept,
  }) => _change((next, current, now) {
    final visible = current
        .visibleOffers(now)
        .where((offer) => offer.order.id == orderId)
        .firstOrNull;
    if (visible == null) {
      final offer = current.offers
          .where((item) => item.order.id == orderId && item.visibleAt(now))
          .firstOrNull;
      if (accept &&
          current.onlineAt(now) &&
          current.active == null &&
          offer != null &&
          !offer.order.prepaid &&
          offer.order.total >
              current.codHeadroomFor(current.walletBalances())) {
        throw const PartnerIssue('COD cash limit reached for this order.');
      }
      throw const PartnerIssue('This offer is no longer available.');
    }
    if (accept) {
      if (!_cityTier.allowsDistance(visible.order.dropDistanceMeters)) {
        throw const PartnerIssue('Order exceeds the delivery distance limit.');
      }
      next['active'] = ActiveDelivery(
        visible.order,
        DeliveryStage.toPickup,
      ).toJson();
      next.remove('queue_at');
    } else {
      next['dismissed'] = [..._strings(next, 'dismissed'), orderId];
      next['incentive_rejections'] = [..._strings(next, 'incentive_rejections'), now.toUtc().toIso8601String()];
    }
  });

  ActiveDelivery _job(
    PartnerSnapshot state,
    String orderId,
    DeliveryStage stage,
  ) {
    final job = state.active;
    if (job == null || job.order.id != orderId || job.stage != stage) {
      throw const PartnerIssue(
        'This step has already changed. Check your active delivery.',
      );
    }
    return job;
  }

  @override
  Future<PartnerSnapshot> advanceDelivery(
    String orderId,
    DeliveryStage expectedStage,
  ) => _change((next, current, now) {
    final job = _job(current, orderId, expectedStage);
    if (job.returnPending) throw const PartnerIssue('Complete the restaurant return first.');
    final stage = switch (expectedStage) {
      DeliveryStage.toPickup => DeliveryStage.atPickup,
      DeliveryStage.atPickup => DeliveryStage.toCustomer,
      DeliveryStage.toCustomer => DeliveryStage.verification,
      DeliveryStage.verification => throw const PartnerIssue(
        'Use Complete Delivery to finish.',
      ),
    };
    next['active'] = {
      ...job.toJson(),
      'stage': stage.name,
      if (stage == DeliveryStage.atPickup) 'restaurant_arrived_at': now.toUtc().toIso8601String(),
      if (stage == DeliveryStage.toCustomer) 'picked_up_at': now.toUtc().toIso8601String(),
    };
  });

  @override
  Future<PartnerSnapshot> submitDeliverySupportRequest(
    String orderId,
    DeliveryStage stage,
    DeliverySupportIssue issue, {
    String note = '',
    int? waitMinutes,
  }) => _change((next, current, now) {
    final job = _job(current, orderId, stage);
    if (job.returnPending) throw const PartnerIssue('Use the return screen for this order.');
    if (!DeliverySupportIssue.forStage(
      stage,
      prepaid: job.order.prepaid,
    ).contains(issue)) {
      throw const PartnerIssue(
        'Choose an issue for the current delivery step.',
      );
    }
    if (waitMinutes != null &&
        (issue != DeliverySupportIssue.orderNotReady || waitMinutes <= 0)) {
      throw const PartnerIssue('Choose a valid wait time.');
    }

    final existing = _rows(next, _supportRequestsKey);
    final number = (existing.length + 1).toString().padLeft(4, '0');
    final request = DeliverySupportRequest(
      id: 'SUP-$number',
      orderId: orderId,
      stage: stage,
      issue: issue,
      note: note.trim(),
      waitMinutes: waitMinutes,
    );
    next[_supportRequestsKey] = [...existing, request.toJson()];
  });

  @override
  Future<PartnerSnapshot> sendDeliveryMessage(
    String orderId,
    DeliveryChatRecipient recipient,
    String text,
  ) => _change((next, current, now) {
    final job = current.active;
    final currentRecipient = switch (job?.stage) {
      DeliveryStage.toPickup ||
      DeliveryStage.atPickup => DeliveryChatRecipient.restaurant,
      DeliveryStage.toCustomer || DeliveryStage.verification => DeliveryChatRecipient.customer,
      _ => null,
    };
    if (job == null ||
        job.order.id != orderId ||
        job.returnPending || recipient != currentRecipient) {
      throw const PartnerIssue(
        'This chat is unavailable for this delivery step.',
      );
    }
    final message = text.trim();
    if (message.isEmpty) {
      throw const PartnerIssue('Enter a message before sending.');
    }
    final reply =
        demoChatReplies[recipient]?[message] ??
        switch (recipient) {
          DeliveryChatRecipient.restaurant =>
            'Thanks. We’ll check your message at the pickup counter.',
          DeliveryChatRecipient.customer => 'Thanks for letting me know.',
        };
    next['active'] = {
      ...job.toJson(),
      'chat': {
        for (final entry in job.chatHistory.entries)
          entry.key.name: [for (final m in entry.value) m.toJson()],
        recipient.name: [
          for (final m in job.chatHistory[recipient] ?? <DeliveryChatMessage>[]) m.toJson(),
          DeliveryChatMessage(message, fromRider: true).toJson(),
          DeliveryChatMessage(reply).toJson(),
        ],
      },
    };
  });

  @override
  Future<PartnerSnapshot> reportCustomerUnavailable(String orderId, DeliveryStage stage, DeliverySupportIssue issue, {String note = ''}) => _change((next, current, now) {
    final job = _job(current, orderId, stage);
    if (!job.hasFood || job.returnPending || job.verified || job.payment != null) {
      throw const PartnerIssue('Customer wait is not available for this step. Use Help.');
    }
    if (![DeliverySupportIssue.customerNotResponding, DeliverySupportIssue.deliveryAddress, DeliverySupportIssue.gateEntry].contains(issue)) {
      throw const PartnerIssue('Choose a customer issue.');
    }
    if (job.customerWaitStartedAt != null) return;
    final requests = _rows(next, _supportRequestsKey);
    next[_supportRequestsKey] = [...requests, DeliverySupportRequest(
      id: 'SUP-${(requests.length + 1).toString().padLeft(4, '0')}',
      orderId: orderId, stage: stage, issue: issue, note: note.trim(),
    ).toJson()];
    next['active'] = {...job.toJson(), 'customer_wait_started_at': now.toUtc().toIso8601String()};
  });

  @override
  Future<PartnerSnapshot> resolveCustomerWait(String orderId, DeliveryStage stage) => _change((next, current, now) {
    final job = _job(current, orderId, stage);
    if (job.returnPending) throw const PartnerIssue('Return is in progress.');
    next['active'] = {...job.toJson(), 'customer_wait_started_at': null};
  });

  void _recordCancellation(Map<String, dynamic> next, ActiveDelivery job, DateTime now, String reason, {required bool returned, String note = ''}) {
    final history = _rows(next, 'cancelled_deliveries');
    if (history.any((row) => row['order_id'] == job.order.id)) throw const PartnerIssue('This order is already cancelled.');
    next['cancelled_deliveries'] = [...history, {
      'order_id': job.order.id, 'restaurant': job.order.restaurant, 'reason': reason,
      'note': note, 'returned': returned, 'at': now.toUtc().toIso8601String(),
    }];
    next.remove('active');
  }

  @override
  Future<PartnerSnapshot> cancelOrReturnDelivery(String orderId, DeliveryStage stage, String reason, {String note = ''}) => _change((next, current, now) {
    final job = _job(current, orderId, stage);
    if (!job.canCancel && !job.canReturnUnpaidCod) {
      throw const PartnerIssue('This order cannot be returned from its current status. Contact support.');
    }
    final reasons = job.canReturnUnpaidCod
        ? const [unpaidCodReturnReason]
        : job.hasFood
            ? dropoffCancellationReasons
            : pickupCancellationReasons;
    if (!reasons.contains(reason) || (reason == 'Other' && note.trim().isEmpty)) throw const PartnerIssue('Choose a reason and describe other issues.');
    if (job.hasFood) {
      next['active'] = {...job.toJson(), 'return_reason': reason, 'return_note': note.trim()};
    } else {
      _recordCancellation(next, job, now, reason, returned: false, note: note.trim());
    }
  });

  @override
  Future<PartnerSnapshot> confirmRestaurantReturn(String orderId) => _change((next, current, now) {
    final job = current.active;
    if (job == null || job.order.id != orderId || !job.canConfirmReturn) {
      throw const PartnerIssue('No eligible restaurant return. Contact support.');
    }
    final row = next['active'] as Map<String, dynamic>;
    _recordCancellation(next, job, now, job.returnReason!, returned: true, note: row['return_note'] as String? ?? '');
  });

  @override
  Future<PartnerSnapshot> verifyDelivery(String orderId, String pin) =>
      _change((next, current, now) {
        final job = _job(current, orderId, DeliveryStage.verification);
        if (job.returnPending) throw const PartnerIssue('Return is in progress.');
        if (job.order.demoCustomerPin != pin)
          throw const PartnerIssue('Incorrect PIN. Check the four digits.');
        next['active'] = {...job.toJson(), 'verified': true, 'customer_wait_started_at': null};
      });

  @override
  Future<PartnerSnapshot> confirmPayment(
    String orderId, PaymentMode mode, {int? collectedAmount}) =>
      _change((next, current, now) {
        final job = _job(current, orderId, DeliveryStage.verification);
        if (job.returnPending) throw const PartnerIssue('Return is in progress.');
        if (!job.verified)
          throw const PartnerIssue('Verify the customer PIN first.');
        if (job.payment == mode) return;
        if (job.payment != null) {
          throw const PartnerIssue(
            'The payment for this order is already confirmed.',
          );
        }
        if (job.order.prepaid != (mode == PaymentMode.prepaid)) {
          throw const PartnerIssue(
            'Select a payment method that matches the order.',
          );
        }
        if (mode == PaymentMode.cash) {
          if (collectedAmount != job.order.total || job.order.total <= 0) {
            throw const PartnerIssue('Collected cash must match the order bill.');
          }
          next['wallet_cash_entries'] = [
            ..._rows(next, 'wallet_cash_entries'),
            CashLedgerEntry(
              orderId,
              CashEntryKind.collected,
              job.order.total,
              now,
            ).toJson(),
          ];
        }
        next['active'] = {...job.toJson(), 'payment': mode.name};
      });

  @override
  Future<PartnerSnapshot> completeDelivery(String orderId) =>
      _change((next, current, now) {
        final job = _job(current, orderId, DeliveryStage.verification);
        if (job.returnPending) throw const PartnerIssue('Return is in progress.');
        if (!job.verified || job.payment == null) {
          throw const PartnerIssue(
            'Complete PIN verification and payment confirmation first.',
          );
        }
        final completed = _rows(next, 'completions');
        if (completed.any((row) => row['order_id'] == orderId)) {
          throw const PartnerIssue('This order is already complete.');
        }
        next['completions'] = [
          ...completed,
          {
            'order_id': orderId,
            'at': now.toUtc().toIso8601String(),
            'payment': job.payment!.name,
            'bill': job.order.bill.toJson(),
            if (job.restaurantArrivedAt != null) 'restaurant_arrived_at': job.restaurantArrivedAt!.toUtc().toIso8601String(),
            if (job.pickedUpAt != null) 'picked_up_at': job.pickedUpAt!.toUtc().toIso8601String(),
            if (job.order.riderPay case final pay?) 'rider_pay': pay.toJson(),
          },
        ];
        next.remove('active');
      });

  // Settle only closed IST days; subsequent rejections cannot revoke a credit.
  bool _settleIncentives(Map<String, dynamic> data, DateTime now) {
    final today = walletDay(now);
    final saved = data['incentive_next_day'] as String?;
    if (saved == null) {
      data['incentive_next_day'] = dayKey(today);
      return true;
    }
    var date = DateTime.parse('${saved}T00:00:00Z');
    if (!date.isBefore(today)) return false;
    final credits = [..._rows(data, _dailyBonusCreditsKey)];
    while (date.isBefore(today)) {
      final cutoff = date.add(const Duration(days: 1)).subtract(const Duration(hours: 5, minutes: 30));
      final stamp = cutoff.subtract(const Duration(microseconds: 1));
      final progress = _snapshot(data).dailyBonusProgress(stamp, asOf: cutoff);
      final tier = progress.payable;
      if (tier != null && !credits.any((row) =>
          (DailyBonusTier.part.any((t) => t.name == row['tier']) || DailyBonusTier.full.any((t) => t.name == row['tier'])) &&
          walletDay(DateTime.parse(row['at'] as String)) == date)) {
        credits.add({'tier': tier.name, 'amount': tier.credit, 'at': stamp.toIso8601String()});
      }
      date = date.add(const Duration(days: 1));
    }
    data[_dailyBonusCreditsKey] = credits;
    data['incentive_next_day'] = dayKey(today);
    return true;
  }

  @override
  Future<PartnerSnapshot> claimLunchBonus() => _change((next, current, now) {
    if (current.lunchBonusClaimed)
      throw const PartnerIssue('This demo bonus was already claimed.');
    throw const PartnerIssue('This legacy offer has ended. See daily incentives.');
  });

  @override
  Future<PartnerSnapshot> refreshWallet() => _change((next, current, now) {});

  @override
  Future<PartnerSnapshot> recordDemoCashDeposit(
    int amount,
    String reference,
  ) => _change((next, current, now) {
    final existing = current.wallet.cashEntries
        .where(
          (entry) =>
              entry.kind == CashEntryKind.deposit &&
              entry.reference == reference,
        )
        .firstOrNull;
    if (existing != null) {
      if (existing.amount == amount) return;
      throw const PartnerIssue('This deposit reference is already in use.');
    }
    if (!current.signedIn || reference.trim().isEmpty ||
        amount <= 0 ||
        amount > current.walletBalances().cashOwed) {
      throw const PartnerIssue('Enter an amount within your COD cash owed.');
    }
    next['wallet_cash_entries'] = [
      ..._rows(next, 'wallet_cash_entries'),
      CashLedgerEntry(reference, CashEntryKind.deposit, amount, now).toJson(),
    ];
  });

  @override
  Future<PartnerSnapshot> closeDemoWalletCycle() =>
      _change((next, current, now) {
        if (current.walletBalance == 0) return;
        _recordSettlement(
          next,
          now.add(const Duration(microseconds: 1)),
          demoClose: true,
        );
      });

  @override
  Future<PartnerSnapshot> updateDemoPayout(
    String settlementId,
    PayoutStatus status,
  ) => _change((next, current, now) {
    final record = current.wallet.settlements
        .where((entry) => entry.id == settlementId)
        .firstOrNull;
    if (record == null) throw const PartnerIssue('Payout record unavailable.');
    if (record.status == status) return;
    final allowed = switch (record.status) {
      PayoutStatus.pending =>
        status == PayoutStatus.paid || status == PayoutStatus.failed,
      PayoutStatus.failed => status == PayoutStatus.pending,
      PayoutStatus.paid || PayoutStatus.noPayout => false,
    };
    if (!allowed)
      throw const PartnerIssue('This payout status cannot be changed.');
    next['wallet_settlements'] = [
      for (final row in _rows(next, 'wallet_settlements'))
        if (row['cutoff'] == settlementId)
          {
            ...row,
            'status': status.name,
            if (status == PayoutStatus.paid)
              'paid_at': now.toUtc().toIso8601String(),
          }
        else
          row,
    ];
  });

  @override
  Future<PartnerSnapshot> requestBankChange(PayoutAccount account, String reason) =>
      _change((next, current, now) {
        if (!current.signedIn) throw const PartnerIssue('Sign in first.');
        if (current.bankChangeRequests.any((r) => r.status == BankChangeStatus.pending)) {
          throw const PartnerIssue('A bank change request is already pending.');
        }
        final detail = reason.trim();
        if (account.bank.trim().isEmpty || account.holder.trim().isEmpty ||
            account.bank.length > 80 || account.holder.length > 80 ||
            !RegExp(r'^\d{4}$').hasMatch(account.lastFour) ||
            !RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(account.ifsc) ||
            account.upi.length > 100 ||
            (account.upi.isNotEmpty && !RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(account.upi)) ||
            detail.length < 10 || detail.length > 300) {
          throw const PartnerIssue('Check the new bank details and reason.');
        }
        final request = BankChangeRequest(
          id: 'BANK-${now.microsecondsSinceEpoch}-${current.bankChangeRequests.length + 1}',
          account: account, reason: detail, createdAt: now,
        );
        next['bank_change_requests'] = [request.toJson(), ...current.bankChangeRequests.map((r) => r.toJson())];
        // Do not change the active payout destination while review is pending.
      });

  @override
  Future<PartnerSnapshot> withdrawBankChange(String requestId) =>
      _change((next, current, now) {
        if (!current.signedIn) throw const PartnerIssue('Sign in first.');
        _resolveBankChange(next, current, now, requestId, BankChangeStatus.withdrawn, 'Withdrawn by rider.');
      });

  // Test fixture only; not in the rider repository interface or any rider UI.
  // Production review must run on an authenticated, authorized support server.
  @visibleForTesting
  Future<PartnerSnapshot> reviewDemoBankChange(String requestId, {required bool approved, String note = ''}) =>
      _change((next, current, now) {
        _resolveBankChange(next, current, now, requestId,
          approved ? BankChangeStatus.approved : BankChangeStatus.rejected, note.trim());
      });

  void _resolveBankChange(Map<String, dynamic> next, PartnerSnapshot current,
      DateTime now, String requestId, BankChangeStatus status, String note) {
    final request = current.bankChangeRequests.where((r) => r.id == requestId).firstOrNull;
    if (request == null || request.status != BankChangeStatus.pending) {
      throw const PartnerIssue('This bank change request is no longer pending.');
    }
    final resolved = request.resolved(status, now, note);
    next['bank_change_requests'] = [
      for (final item in current.bankChangeRequests)
        (item.id == requestId ? resolved : item).toJson(),
    ];
    if (status == BankChangeStatus.approved) {
      // One serialized write changes both review status and payout account.
      next['bank'] = request.account.toJson();
    }
  }

  @override
  Future<PartnerSnapshot> submitInsuranceDemo() =>
      _change((next, current, now) {
        next['insurance_submitted'] = true;
      });

  @override
  Future<PartnerSnapshot> updateEmergencyContact(String name, String phone) =>
      _change((next, current, now) {
        next['emergency_name'] = name;
        next['emergency_phone'] = phone;
      });

  @override
  Future<PartnerSnapshot> updatePreferences({bool? nightMode}) =>
      _change((next, current, now) {
        if (nightMode != null) next['night_mode'] = nightMode;
      });

  @override
  Future<PartnerSnapshot> markNotificationsRead(Set<String> ids) =>
      _change((next, current, now) {
        next['read_notification_ids'] = {
          ...current.readNotificationIds,
          ...ids,
        }.toList();
      });
}
