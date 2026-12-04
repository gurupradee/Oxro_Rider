import 'dart:math' as math;

const _istOffset = Duration(hours: 5, minutes: 30);

DateTime walletIst(DateTime time) => time.toUtc().add(_istOffset);

/// Calendar date in India represented as a UTC date for grouping and display.
DateTime walletDay(DateTime time) {
  final local = walletIst(time);
  return DateTime.utc(local.year, local.month, local.day);
}

/// The weekly cycle closes Sunday night, at 00:00 Monday in India.
DateTime walletWeekStart(DateTime time) {
  final local = walletIst(time);
  return DateTime.utc(
    local.year,
    local.month,
    local.day - (local.weekday - DateTime.monday),
  ).subtract(_istOffset);
}

enum CashEntryKind { collected, deposit }

class CashLedgerEntry {
  const CashLedgerEntry(this.reference, this.kind, this.amount, this.at);

  final String reference;
  final CashEntryKind kind;
  final int amount;
  final DateTime at;

  factory CashLedgerEntry.fromJson(Map<String, dynamic> json) =>
      CashLedgerEntry(
        json['reference'] as String,
        CashEntryKind.values.byName(json['kind'] as String),
        json['amount'] as int,
        DateTime.parse(json['at'] as String),
      );

  Map<String, Object> toJson() => {
    'reference': reference,
    'kind': kind.name,
    'amount': amount,
    'at': at.toUtc().toIso8601String(),
  };
}

class WalletAdjustment {
  const WalletAdjustment(this.reference, this.amount, this.at);

  final String reference;
  final int amount;
  final DateTime at;

  factory WalletAdjustment.fromJson(Map<String, dynamic> json) =>
      WalletAdjustment(
        json['reference'] as String,
        json['amount'] as int,
        DateTime.parse(json['at'] as String),
      );
}

/// All demo amounts use the same whole-rupee units as DeliveryOrder.
class SettlementAmounts {
  const SettlementAmounts(this.earnings, this.cashOwed, this.adjustmentsOwed);

  final int earnings;
  final int cashOwed;
  final int adjustmentsOwed;

  int get cashOffset => math.min(earnings, cashOwed);
  int get adjustmentOffset => math.min(earnings - cashOffset, adjustmentsOwed);
  int get payout => earnings - cashOffset - adjustmentOffset;
  int get cashCarried => cashOwed - cashOffset;
  int get adjustmentsCarried => adjustmentsOwed - adjustmentOffset;
}

enum PayoutStatus { pending, paid, failed, noPayout }

class SettlementEarningLine {
  const SettlementEarningLine(this.label, this.amount, {this.orderId, this.at});

  final String label;
  final int amount;
  final String? orderId;
  final DateTime? at;

  factory SettlementEarningLine.fromJson(Map<String, dynamic> json) =>
      SettlementEarningLine(
        json['label'] as String,
        json['amount'] as int,
        orderId: json['order_id'] as String?,
        at: json['at'] is String
            ? DateTime.tryParse(json['at'] as String)
            : null,
      );

  Map<String, Object> toJson() => {
    'label': label,
    'amount': amount,
    if (orderId case final id?) 'order_id': id,
    if (at case final time?) 'at': time.toUtc().toIso8601String(),
  };
}

class WeeklySettlement {
  const WeeklySettlement({
    required this.cutoff,
    required this.amounts,
    required this.destination,
    required this.status,
    this.demoClose = false,
    this.paidAt,
    this.earningsLines = const [],
  });

  final DateTime cutoff;
  final SettlementAmounts amounts;
  final String destination;
  final PayoutStatus status;
  final bool demoClose;
  final DateTime? paidAt;
  final List<SettlementEarningLine> earningsLines;

  String get id => cutoff.toUtc().toIso8601String();

  factory WeeklySettlement.fromJson(Map<String, dynamic> json) =>
      WeeklySettlement(
        cutoff: DateTime.parse(json['cutoff'] as String),
        amounts: SettlementAmounts(
          json['earnings'] as int,
          json['cash_owed'] as int,
          json['adjustments_owed'] as int,
        ),
        destination: json['destination'] as String,
        status: PayoutStatus.values.byName(json['status'] as String),
        demoClose: json['demo_close'] == true,
        paidAt: json['paid_at'] is String
            ? DateTime.tryParse(json['paid_at'] as String)
            : null,
        earningsLines: [
          for (final row
              in json['earnings_lines'] as List<dynamic>? ?? const [])
            SettlementEarningLine.fromJson(row as Map<String, dynamic>),
        ],
      );

  Map<String, Object> toJson() => {
    'cutoff': id,
    'earnings': amounts.earnings,
    'cash_owed': amounts.cashOwed,
    'adjustments_owed': amounts.adjustmentsOwed,
    'destination': destination,
    'status': status.name,
    'demo_close': demoClose,
    if (paidAt != null) 'paid_at': paidAt!.toUtc().toIso8601String(),
    if (earningsLines.isNotEmpty)
      'earnings_lines': [for (final line in earningsLines) line.toJson()],
  };
}

class WalletLedger {
  const WalletLedger({
    this.cashCap = 1500,
    this.cashEntries = const [],
    this.adjustments = const [],
    this.settlements = const [],
    this.closedThrough,
  });

  final int cashCap;
  final List<CashLedgerEntry> cashEntries;
  final List<WalletAdjustment> adjustments;
  final List<WeeklySettlement> settlements;
  final DateTime? closedThrough;

  SettlementAmounts balances(int earningsBeforeSettlement, {DateTime? before}) {
    bool includes(DateTime at) => before == null || at.isBefore(before);
    var earnings = earningsBeforeSettlement;
    var cash = 0;
    var adjustmentBalance = 0;
    for (final entry in cashEntries.where((entry) => includes(entry.at))) {
      cash += entry.kind == CashEntryKind.collected
          ? entry.amount
          : -entry.amount;
    }
    for (final entry in adjustments.where((entry) => includes(entry.at))) {
      adjustmentBalance += entry.amount;
    }
    for (final record in settlements) {
      if (before != null && record.cutoff.isAfter(before)) continue;
      earnings -= record.amounts.earnings;
      cash -= record.amounts.cashOffset;
      adjustmentBalance -= record.amounts.adjustmentOffset;
    }
    return SettlementAmounts(
      math.max(0, earnings),
      math.max(0, cash),
      math.max(0, adjustmentBalance),
    );
  }

  int get unresolvedPayouts => settlements
      .where(
        (entry) =>
            entry.status == PayoutStatus.pending ||
            entry.status == PayoutStatus.failed,
      )
      .fold(0, (total, entry) => total + entry.amounts.payout);
}
