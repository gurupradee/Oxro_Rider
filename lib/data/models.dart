import 'package:intl/intl.dart';

import 'daily_bonus.dart';
import 'order_pay.dart';
import 'rider_setup.dart';
import 'wallet_ledger.dart';

export 'daily_bonus.dart';
export 'order_pay.dart';
export 'rider_setup.dart';
export 'wallet_ledger.dart';

String rupees(int amount) =>
    '₹${NumberFormat.decimalPattern('en_IN').format(amount)}';
String dayKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
String dateLabel(DateTime date, [String format = 'EEE, d MMM']) =>
    DateFormat(format, 'en').format(date);
DateTime calendarDay(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);

enum DeliveryStage { toPickup, atPickup, toCustomer, verification }

enum DeliverySupportIssue {
  pickupPin('Wrong pickup pin'),
  // Retained to deserialize support requests saved by earlier app versions.
  restaurantClosed('Restaurant closed'),
  orderNotReady('Order not ready'),
  pickupIdMismatch('Pickup ID mismatch'),
  customerNotResponding('Customer not responding'),
  deliveryAddress('Wrong delivery address'),
  gateEntry('Gate entry issue'),
  otp('Customer OTP issue'),
  paymentPending('Customer payment pending'),
  upiConfirmation('UPI confirmation issue'),
  prepaidStatus('Prepaid payment status');

  const DeliverySupportIssue(this.label);
  final String label;

  static List<DeliverySupportIssue> forStage(
    DeliveryStage stage, {
    required bool prepaid,
  }) => switch (stage) {
    DeliveryStage.toPickup => const [pickupPin],
    DeliveryStage.atPickup => const [orderNotReady, pickupIdMismatch],
    DeliveryStage.toCustomer => const [
      customerNotResponding,
      deliveryAddress,
      gateEntry,
    ],
    DeliveryStage.verification => [
      customerNotResponding, deliveryAddress, gateEntry,
      otp,
      if (prepaid) prepaidStatus else ...[paymentPending, upiConfirmation],
    ],
  };
}

class DeliverySupportRequest {
  const DeliverySupportRequest({
    required this.id,
    required this.orderId,
    required this.stage,
    required this.issue,
    this.note = '',
    this.waitMinutes,
  });

  final String id;
  final String orderId;
  final DeliveryStage stage;
  final DeliverySupportIssue issue;
  final String note;
  final int? waitMinutes;

  factory DeliverySupportRequest.fromJson(Map<String, dynamic> json) =>
      DeliverySupportRequest(
        id: json['id'] as String,
        orderId: json['order_id'] as String,
        stage: DeliveryStage.values.byName(json['stage'] as String),
        issue: DeliverySupportIssue.values.byName(json['issue'] as String),
        note: json['note'] as String? ?? '',
        waitMinutes: json['wait_minutes'] as int?,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'order_id': orderId,
    'stage': stage.name,
    'issue': issue.name,
    'note': note,
    if (waitMinutes != null) 'wait_minutes': waitMinutes,
  };
}

enum DeliveryChatRecipient {
  restaurant('Restaurant'),
  customer('Customer');

  const DeliveryChatRecipient(this.label);
  final String label;
}

class DeliveryChatMessage {
  const DeliveryChatMessage(this.text, {this.fromRider = false});

  final String text;
  final bool fromRider;

  factory DeliveryChatMessage.fromJson(Map<String, dynamic> json) =>
      DeliveryChatMessage(
        json['text'] as String,
        fromRider: json['from_rider'] == true,
      );

  Map<String, Object> toJson() => {'text': text, 'from_rider': fromRider};
}

enum DeliveryInstruction {
  leaveAtDoor('Leave at door'),
  leaveWithGuard('Leave with guard'),
  bewareOfDog('Beware of dog'),
  dontRingBell('Don’t ring bell'),
  avoidCalling('Avoid calling'),
  callOnArrival('Call on arrival');

  const DeliveryInstruction(this.label);
  final String label;
}

enum PaymentMode {
  prepaid('Prepaid'),
  cash('Cash'),
  upi('UPI');

  const PaymentMode(this.label);
  final String label;
}

class MenuItem {
  const MenuItem(this.quantity, this.name, this.note, this.price, this.image);
  final int quantity;
  final String name;
  final String note;
  final int price;
  final String image;
}

class OrderBill {
  const OrderBill({
    required this.itemTotalPaise,
    required this.totalRupees,
    this.deliveryFeePaise = 0,
    this.platformFeePaise = 0,
    this.payOnDeliveryFeePaise = 0,
    this.foodGstPaise = 0,
    this.deliveryGstPaise = 0,
    this.platformGstPaise = 0,
    this.payOnDeliveryGstPaise = 0,
  });

  factory OrderBill.demo(int itemTotalRupees, {required bool prepaid}) {
    final items = itemTotalRupees * 100;
    const deliveryFee = 2400;
    const platformFee = 1499;
    final payOnDeliveryFee = prepaid ? 0 : 400;
    final foodGst = _percent(items, 5);
    final deliveryGst = _percent(deliveryFee, 5);
    final platformGst = _percent(platformFee, 18);
    final payOnDeliveryGst = _percent(payOnDeliveryFee, 18);
    final grandTotal = items + deliveryFee + platformFee + payOnDeliveryFee +
        foodGst + deliveryGst + platformGst + payOnDeliveryGst;
    return OrderBill(
      itemTotalPaise: items,
      deliveryFeePaise: deliveryFee,
      platformFeePaise: platformFee,
      payOnDeliveryFeePaise: payOnDeliveryFee,
      foodGstPaise: foodGst,
      deliveryGstPaise: deliveryGst,
      platformGstPaise: platformGst,
      payOnDeliveryGstPaise: payOnDeliveryGst,
      totalRupees: (grandTotal + 99) ~/ 100,
    );
  }

  factory OrderBill.fromJson(Map<String, dynamic> json) => OrderBill(
    itemTotalPaise: json['item_total_paise'] as int,
    totalRupees: json['total_rupees'] as int,
    deliveryFeePaise: json['delivery_fee_paise'] as int,
    platformFeePaise: json['platform_fee_paise'] as int,
    payOnDeliveryFeePaise: json['pay_on_delivery_fee_paise'] as int,
    foodGstPaise: json['food_gst_paise'] as int,
    deliveryGstPaise: json['delivery_gst_paise'] as int,
    platformGstPaise: json['platform_gst_paise'] as int,
    payOnDeliveryGstPaise: json['pay_on_delivery_gst_paise'] as int,
  );

  final int itemTotalPaise;
  final int totalRupees;
  final int deliveryFeePaise;
  final int platformFeePaise;
  final int payOnDeliveryFeePaise;
  final int foodGstPaise;
  final int deliveryGstPaise;
  final int platformGstPaise;
  final int payOnDeliveryGstPaise;

  int get totalGstPaise =>
      foodGstPaise + deliveryGstPaise + platformGstPaise + payOnDeliveryGstPaise;
  int get otherChargesPaise =>
      deliveryFeePaise + platformFeePaise + payOnDeliveryFeePaise;
  int get grandTotalPaise => itemTotalPaise + otherChargesPaise + totalGstPaise;
  int get roundOffPaise => totalRupees * 100 - grandTotalPaise;

  static int _percent(int paise, int rate) => (paise * rate + 50) ~/ 100;

  Map<String, int> toJson() => {
    'item_total_paise': itemTotalPaise,
    'total_rupees': totalRupees,
    'delivery_fee_paise': deliveryFeePaise,
    'platform_fee_paise': platformFeePaise,
    'pay_on_delivery_fee_paise': payOnDeliveryFeePaise,
    'food_gst_paise': foodGstPaise,
    'delivery_gst_paise': deliveryGstPaise,
    'platform_gst_paise': platformGstPaise,
    'pay_on_delivery_gst_paise': payOnDeliveryGstPaise,
  };
}

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;

  String get mapsQuery => '$latitude,$longitude';
}

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.restaurant,
    required this.pickupAddress,
    required this.dropAddress,
    required this.customer,
    required this.rating,
    required this.pickupKm,
    required this.totalKm,
    required this.pickupMinutes,
    required this.dropMinutes,
    required int payout,
    required int surge,
    required this.image,
    required this.items,
    this.prepaid = true,
    this.pickupCode,
    this.demoCustomerPin,
    this.pickupPoint,
    this.dropPoint,
    this.restaurantImage,
    this.customerPhone,
    this.deliveryInstructions = const [],
    this.deliveryNote = '',
    this.customerMessages = const [],
    this.restaurantMessages = const [],
    this.riderPay,
    OrderBill? bill,
  }) : _legacyPayout = payout,
       _legacySurge = surge,
       _bill = bill;
  final String id;
  final String restaurant;
  final String pickupAddress;
  final String dropAddress;
  final String customer;
  final String rating;
  final double pickupKm;
  final double totalKm;
  final int pickupMinutes;
  final int dropMinutes;
  final int _legacyPayout;
  final int _legacySurge;
  final OrderPay? riderPay;
  final OrderBill? _bill;
  final String image;
  final List<MenuItem> items;
  final bool prepaid;
  final String? pickupCode;
  final String? demoCustomerPin;
  final GeoPoint? pickupPoint;
  final GeoPoint? dropPoint;
  final String? restaurantImage;
  final String? customerPhone;
  final List<DeliveryInstruction> deliveryInstructions;
  final String deliveryNote;
  final List<String> customerMessages;
  final List<String> restaurantMessages;

  int get payout => riderPay?.total ?? _legacyPayout;
  int get surge => riderPay?.incentivePay ?? _legacySurge;
  int get dropDistanceMeters => ((totalKm - pickupKm) * 1000).round();
  int get itemTotal => items.fold(0, (value, item) => value + item.price);
  OrderBill get bill => _bill ?? OrderBill.demo(itemTotal, prepaid: prepaid);
  int get total => bill.totalRupees;
  int get itemCount => items.fold(0, (value, item) => value + item.quantity);
  String get itemSummary =>
      items.map((item) => '${item.quantity}x ${item.name}').join(', ');
  String get paymentLabel => prepaid ? 'Prepaid' : 'COD ${rupees(total)}';
  String get dropKm => (totalKm - pickupKm).toStringAsFixed(1);
  String get pickupMapDestination => pickupPoint?.mapsQuery ?? pickupAddress;
  String get dropMapDestination => dropPoint?.mapsQuery ?? dropAddress;
  bool get prefersNoCalls =>
      deliveryInstructions.contains(DeliveryInstruction.avoidCalling);

  DeliveryOrder copyWith({
    String? id,
    String? pickupCode,
    String? demoCustomerPin,
    OrderPay? riderPay,
    OrderBill? bill,
  }) => DeliveryOrder(
    id: id ?? this.id,
    pickupCode: pickupCode ?? this.pickupCode,
    demoCustomerPin: demoCustomerPin ?? this.demoCustomerPin,
    restaurant: restaurant,
    pickupAddress: pickupAddress,
    dropAddress: dropAddress,
    customer: customer,
    customerPhone: customerPhone,
    rating: rating,
    pickupKm: pickupKm,
    totalKm: totalKm,
    pickupMinutes: pickupMinutes,
    dropMinutes: dropMinutes,
    payout: _legacyPayout,
    surge: _legacySurge,
    riderPay: riderPay ?? this.riderPay,
    bill: bill ?? _bill,
    image: image,
    restaurantImage: restaurantImage,
    items: items,
    prepaid: prepaid,
    deliveryInstructions: deliveryInstructions,
    deliveryNote: deliveryNote,
    customerMessages: customerMessages,
    restaurantMessages: restaurantMessages,
    pickupPoint: pickupPoint,
    dropPoint: dropPoint,
  );
}

class DeliveryOffer {
  const DeliveryOffer(this.order, this.opensAt, this.expiresAt);
  final DeliveryOrder order;
  final DateTime opensAt;
  final DateTime expiresAt;

  bool visibleAt(DateTime now) =>
      !now.isBefore(opensAt) && now.isBefore(expiresAt);
}

class ActiveDelivery {
  const ActiveDelivery(
    this.order,
    this.stage, {
    this.verified = false,
    this.payment,
    this.chatHistory = const {},
    this.restaurantArrivedAt,
    this.pickedUpAt,
    this.customerWaitStartedAt,
    this.returnReason,
  });
  final DeliveryOrder order;
  final DeliveryStage stage;
  final bool verified;
  final PaymentMode? payment;
  final Map<DeliveryChatRecipient, List<DeliveryChatMessage>> chatHistory;
  final DateTime? restaurantArrivedAt;
  final DateTime? pickedUpAt;
  final DateTime? customerWaitStartedAt;
  final String? returnReason;
  bool get returnPending => returnReason != null;
  bool get hasFood => stage == DeliveryStage.toCustomer || stage == DeliveryStage.verification;
  bool get canCancel => !verified && payment == null && !returnPending;
  bool get _verifiedUnpaidCod =>
      stage == DeliveryStage.verification &&
      verified &&
      !order.prepaid &&
      payment == null;

  bool get canReturnUnpaidCod => _verifiedUnpaidCod && !returnPending;

  bool get canConfirmReturn =>
      returnPending &&
      hasFood &&
      payment == null &&
      (!verified || (_verifiedUnpaidCod && returnReason == unpaidCodReturnReason));

  Map<String, Object?> toJson() => {
    'order_id': order.id,
    'bill': order.bill.toJson(),
    if (order.riderPay case final pay?) 'rider_pay': pay.toJson(),
    'stage': stage.name,
    'verified': verified,
    'payment': payment?.name,
    if (restaurantArrivedAt != null) 'restaurant_arrived_at': restaurantArrivedAt!.toUtc().toIso8601String(),
    if (pickedUpAt != null) 'picked_up_at': pickedUpAt!.toUtc().toIso8601String(),
    if (customerWaitStartedAt != null) 'customer_wait_started_at': customerWaitStartedAt!.toUtc().toIso8601String(),
    if (returnReason != null) 'return_reason': returnReason,

    if (chatHistory.isNotEmpty)
      'chat': {
        for (final entry in chatHistory.entries)
          entry.key.name: [for (final message in entry.value) message.toJson()],
      },
  };
}

class CancelledDelivery {
  const CancelledDelivery(this.orderId, this.restaurant, this.reason, this.at, this.returned);
  final String orderId, restaurant, reason;
  final DateTime at;
  final bool returned;
  factory CancelledDelivery.fromJson(Map<String, dynamic> json) => CancelledDelivery(
    json['order_id'] as String, json['restaurant'] as String, json['reason'] as String,
    DateTime.parse(json['at'] as String).toLocal(), json['returned'] == true,
  );
}

const pickupCancellationReasons = ['Food not ready', 'Order unavailable', 'Vehicle breakdown', 'Other'];
const dropoffCancellationReasons = ['Customer not responding', 'Wrong delivery address', 'Customer refused order', 'Vehicle breakdown', 'Other'];
const unpaidCodReturnReason = 'COD payment could not be collected';

class OrderReceipt {
  const OrderReceipt({
    required this.id,
    required this.restaurant,
    required this.customer,
    required this.payout,
    required this.distance,
    required this.rating,
    required this.completedAt,
    required this.payment,
    this.order,
    this.extra = 0,
    this.isSample = false,
  });
  final String id;
  final String restaurant;
  final String customer;
  final int payout;
  final double distance;
  final String rating;
  final DateTime completedAt;
  final PaymentMode payment;
  final DeliveryOrder? order;
  final int extra;
  final bool isSample;

  OrderPay? get riderPay => order?.riderPay;
}

class ShiftSlot {
  const ShiftSlot(
    this.id,
    this.name,
    this.startHour,
    this.startMinute,
    this.capacity, [
    this.surge = 0,
    this.length = duration,
  ]);
  final String id;
  final String name;
  final int startHour;
  final int startMinute;
  final int capacity;
  final int surge;
  final Duration length;
  static const duration = Duration(hours: 4);
  static const customMinHours = 4;
  static const customMaxHours = 15;
  static const customDurationRequirement =
      'Custom shifts must be $customMinHours to $customMaxHours hours.';
  static const _customPrefix = 'custom';

  bool get isCustom => id.startsWith('$_customPrefix-');

  bool get hasAllowedCustomDuration =>
      length >= const Duration(hours: customMinHours) &&
      length <= const Duration(hours: customMaxHours);

  static ShiftSlot? custom(int start, int end) {
    const minutesPerDay = Duration.minutesPerDay;
    if (start < 0 ||
        start >= minutesPerDay ||
        end < 0 ||
        end >= minutesPerDay ||
        start == end) {
      return null;
    }
    return ShiftSlot(
      '$_customPrefix-$start-$end',
      'Custom Shift',
      start ~/ Duration.minutesPerHour,
      start % Duration.minutesPerHour,
      0,
      0,
      Duration(minutes: (end - start) % minutesPerDay),
    );
  }

  static ShiftSlot? customFromId(String id) {
    final parts = id.split('-');
    if (parts.length != 3 || parts.first != _customPrefix) return null;
    final start = int.tryParse(parts[1]);
    final end = int.tryParse(parts[2]);
    if (start == null || end == null) return null;
    final slot = custom(start, end);
    return slot?.id == id ? slot : null;
  }

  DateTime startsOn(DateTime day) =>
      DateTime(day.year, day.month, day.day, startHour, startMinute);

  DateTime endsOn(DateTime day) => DateTime(
    day.year,
    day.month,
    day.day,
    startHour,
    startMinute + length.inMinutes,
  );

  String get time {
    final day = DateTime(2000);
    final start = dateLabel(startsOn(day), 'hh:mm a');
    final endTime = endsOn(day);
    final end = dateLabel(endTime, 'hh:mm a');
    final nextDay = isCustom && endTime.day != day.day ? ' (+1 day)' : '';
    return '$start – $end$nextDay';
  }

  String get durationLabel {
    final hours = length.inHours;
    final minutes = length.inMinutes % Duration.minutesPerHour;
    return [
      if (hours > 0) '${hours}h',
      if (minutes > 0) '${minutes}m',
    ].join(' ');
  }
}

class ShiftBooking {
  const ShiftBooking(this.slot, this.day);
  final ShiftSlot slot;
  final String day;
  String get id => '$day/${slot.id}';
  DateTime get startsAt => slot.startsOn(DateTime.parse(day));
  DateTime get endsAt => slot.endsOn(DateTime.parse(day));

  bool isOpenAt(DateTime now) =>
      !now.isBefore(startsAt) && now.isBefore(endsAt);

  bool overlaps(ShiftBooking other) =>
      startsAt.isBefore(other.endsAt) && other.startsAt.isBefore(endsAt);
}

class DutySession {
  const DutySession(this.booking, this.startedAt, this.endsAt);
  final ShiftBooking booking;
  final DateTime startedAt;
  final DateTime endsAt;
  bool isActive(DateTime now) =>
      !now.isBefore(startedAt) && now.isBefore(endsAt);

  Duration elapsedAt(DateTime now) {
    final end = now.isBefore(endsAt) ? now : endsAt;
    return end.isAfter(startedAt) ? end.difference(startedAt) : Duration.zero;
  }
}

class PayoutAccount {
  const PayoutAccount({
    required this.bank,
    required this.lastFour,
    required this.ifsc,
    required this.upi,
    required this.holder,
  });
  final String bank;
  final String lastFour;
  final String ifsc;
  final String upi;
  final String holder;

  String get label => '$bank •••• $lastFour';

  factory PayoutAccount.fromJson(Map<String, dynamic> json) => PayoutAccount(
    bank: json['bank'] as String,
    lastFour: json['last_four'] as String,
    ifsc: json['ifsc'] as String,
    upi: json['upi'] as String,
    holder: json['holder'] as String,
  );

  Map<String, String> toJson() => {
    'bank': bank,
    'last_four': lastFour,
    'ifsc': ifsc,
    'upi': upi,
    'holder': holder,
  };
}

enum BankChangeStatus { pending, approved, rejected, withdrawn }

/// Demo request contains only masked account details, never a full account number.
class BankChangeRequest {
  const BankChangeRequest({
    required this.id,
    required this.account,
    required this.reason,
    required this.createdAt,
    this.status = BankChangeStatus.pending,
    this.reviewedAt,
    this.reviewNote = '',
  });
  final String id, reason, reviewNote;
  final PayoutAccount account;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final BankChangeStatus status;

  factory BankChangeRequest.fromJson(Map<String, dynamic> json) => BankChangeRequest(
    id: json['id'] as String,
    account: PayoutAccount.fromJson(Map<String, dynamic>.from(json['account'] as Map)),
    reason: json['reason'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    status: BankChangeStatus.values.byName(json['status'] as String),
    reviewedAt: DateTime.tryParse(json['reviewed_at'] as String? ?? ''),
    reviewNote: json['review_note'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'account': account.toJson(), 'reason': reason,
    'created_at': createdAt.toUtc().toIso8601String(), 'status': status.name,
    if (reviewedAt != null) 'reviewed_at': reviewedAt!.toUtc().toIso8601String(),
    'review_note': reviewNote,
  };

  BankChangeRequest resolved(BankChangeStatus value, DateTime at, String note) =>
      BankChangeRequest(id: id, account: account, reason: reason,
        createdAt: createdAt, status: value, reviewedAt: at, reviewNote: note);
}

class WalletWithdrawal {
  const WalletWithdrawal(this.amount, this.at, this.destination);
  final int amount;
  final DateTime at;
  final String destination;
}

class WalletCredit {
  const WalletCredit(
    this.amount,
    this.at, {
    this.label = 'Wallet credit',
    this.dailyBonusTier,
  });

  static const dailyBonusLabel = 'Daily Delivery Bonus';

  final int amount;
  final DateTime at;
  final String label;
  final DailyBonusTier? dailyBonusTier;
}

class PastEarnings {
  const PastEarnings(this.day, this.amount, this.trips, this.extras);
  final DateTime day;
  final int amount;
  final int trips;
  final int extras;
}

class PartnerSnapshot {
  const PartnerSnapshot({
    required this.signedIn,
    required this.nightMode,
    required this.notificationsRead,
    required this.account,
    required this.bookings,
    required this.offers,
    required this.receipts,
    required this.pastEarnings,
    required this.withdrawals,
    required this.credits,
    required this.lunchBonusClaimed,
    required this.insuranceSubmitted,
    required this.emergencyContact,
    required this.emergencyPhone,
    this.bankChangeRequests = const [],
    this.riderSetup = const RiderSetup(),
    this.readNotificationIds = const {},
    this.wallet = const WalletLedger(),
    this.recordedOnlineTime = const {},
    this.incentiveSessions = const [],
    this.incentiveCancellations = const [],
    this.incentiveRejections = const [],
    this.deliverySupportRequests = const [],
    this.cancelledDeliveries = const [],
    this.emergencyContactConfigured = false,
    this.session,
    this.active,
  });
  final bool signedIn;
  final RiderSetup riderSetup;
  final bool nightMode;
  final bool notificationsRead;
  final Set<String> readNotificationIds;
  final PayoutAccount account;
  final List<BankChangeRequest> bankChangeRequests;
  final List<ShiftBooking> bookings;
  final List<DeliveryOffer> offers;
  final List<OrderReceipt> receipts;
  final List<PastEarnings> pastEarnings;
  final List<WalletWithdrawal> withdrawals;
  final List<WalletCredit> credits;
  final WalletLedger wallet;
  final bool lunchBonusClaimed;
  final bool insuranceSubmitted;
  final String emergencyContact;
  final String emergencyPhone;
  final Map<String, Duration> recordedOnlineTime;
  final List<IncentiveSession> incentiveSessions;
  final List<String> incentiveCancellations;
  final List<DateTime> incentiveRejections;
  final List<DeliverySupportRequest> deliverySupportRequests;
  final List<CancelledDelivery> cancelledDeliveries;
  final bool emergencyContactConfigured;
  final DutySession? session;
  final ActiveDelivery? active;

  bool onlineAt(DateTime now) => session?.isActive(now) ?? false;

  Duration onlineTimeFor(ShiftBooking booking, DateTime now) {
    final recorded = recordedOnlineTime[booking.id] ?? Duration.zero;
    final current = session;
    return current != null && current.booking.id == booking.id
        ? recorded + current.elapsedAt(now)
        : recorded;
  }

  List<ShiftBooking> bookingsFor(DateTime day) =>
      bookings.where((booking) => booking.day == dayKey(day)).toList();

  ShiftBooking? openBookingAt(DateTime now, {String? bookingId}) {
    for (final booking in bookings) {
      if ((bookingId == null || booking.id == bookingId) &&
          booking.isOpenAt(now)) {
        return booking;
      }
    }
    return null;
  }

  ShiftBooking? nextBookingAfter(DateTime now) {
    ShiftBooking? next;
    for (final booking in bookings) {
      final start = booking.startsAt;
      if (start.isAfter(now) &&
          (next == null || start.isBefore(next.startsAt))) {
        next = booking;
      }
    }
    return next;
  }

  List<OrderReceipt> receiptsFor(DateTime day, {bool includeSamples = true}) {
    final date = walletDay(day);
    return [
      for (final receipt in receipts)
        if ((includeSamples || !receipt.isSample) &&
            walletDay(receipt.completedAt) == date)
          receipt,
    ];
  }
  int get reservedCodCash {
    final delivery = active;
    if (delivery == null ||
        delivery.order.prepaid ||
        delivery.payment != null) {
      return 0;
    }
    return delivery.order.total;
  }

  int codHeadroomFor(SettlementAmounts balances) =>
      (wallet.cashCap - balances.cashOwed - reservedCodCash)
          .clamp(0, wallet.cashCap)
          .toInt();

  Iterable<DeliveryOffer> get eligibleOffers {
    final headroom = codHeadroomFor(walletBalances());
    return offers.where(
      (offer) =>
          (offer.order.riderPay?.cityTier?.allowsDistance(offer.order.dropDistanceMeters) ?? true) &&
          (offer.order.prepaid ||
          (headroom > 0 && offer.order.total <= headroom)),
    );
  }

  List<DeliveryOffer> visibleOffers(DateTime now) => [
    if (onlineAt(now) && active == null)
      for (final offer in eligibleOffers)
        if (offer.visibleAt(now)) offer,
  ];
  Iterable<WalletCredit> creditsFor(DateTime day) =>
      credits.where((credit) => walletDay(credit.at) == walletDay(day));

  Iterable<WalletCredit> dailyBonusesFor(DateTime day) =>
      creditsFor(day).where((credit) => credit.dailyBonusTier != null);

  DailyBonusProgress dailyBonusProgress(DateTime day, {DateTime? asOf}) {
    final date = walletDay(day);
    final midnight = date.subtract(const Duration(hours: 5, minutes: 30));
    final end = midnight.add(const Duration(days: 1));
    final now = asOf ?? day;
    final sessions = [...incentiveSessions];
    final activeSession = session;
    if (activeSession != null && activeSession.elapsedAt(now) > Duration.zero) {
      sessions.add(IncentiveSession(activeSession.startedAt,
          activeSession.startedAt.add(activeSession.elapsedAt(now))));
    }
    int minutes(int from, int to) => sessions.fold<int>(0, (sum, item) => sum +
      item.overlap(midnight.add(Duration(hours: from)), midnight.add(Duration(hours: to))).inMicroseconds) ~/ Duration.microsecondsPerMinute;
    final key = dayKey(date);
    final incomplete = bookings.where((booking) {
      if (booking.day != key || booking.endsAt.isAfter(now) || booking.endsAt.isAfter(end)) return false;
      final min = switch (booking.slot.id) {
        'lunch-v2' => const Duration(minutes: 225),
        'dinner-v2' => const Duration(minutes: 270),
        _ => booking.slot.length,
      };
      return onlineTimeFor(booking, now) < min;
    }).length;
    return DailyBonusProgress(
      completed: receiptsFor(day).where((receipt) => !receipt.isSample).map((receipt) => receipt.id).toSet().length,
      credited: dailyBonusesFor(day).fold(0, (sum, credit) => sum + credit.amount),
      lunchMinutes: minutes(11, 15), dinnerMinutes: minutes(18, 23),
      cancelled: incentiveCancellations.where((value) => value == key).length,
      incomplete: incomplete,
      rejected: incentiveRejections.where((value) => walletDay(value) == date).length,
    );
  }

  int incentivesFor(DateTime day) =>
      creditsFor(day).fold(0, (sum, credit) => sum + credit.amount);
  int todayTotal(DateTime day) =>
      receiptsFor(day, includeSamples: false)
          .fold<int>(0, (total, trip) => total + trip.payout) +
      incentivesFor(day);
  SettlementAmounts walletBalances({DateTime? before}) {
    bool includes(DateTime at) => before == null || at.isBefore(before);
    final earnings =
        receipts
            .where((receipt) => includes(receipt.completedAt))
            .fold<int>(0, (total, trip) => total + trip.payout) +
        credits
            .where((credit) => includes(credit.at))
            .fold<int>(0, (total, credit) => total + credit.amount) -
        withdrawals
            .where((withdrawal) => includes(withdrawal.at))
            .fold<int>(0, (total, withdrawal) => total + withdrawal.amount);
    return wallet.balances(earnings, before: before);
  }

  int get walletBalance => walletBalances().earnings;
}

class PartnerIssue implements Exception {
  const PartnerIssue(this.message);
  final String message;
}
