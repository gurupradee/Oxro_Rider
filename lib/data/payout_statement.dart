import 'models.dart';

class PayoutStatement {
  PayoutStatement(PartnerSnapshot snapshot)
    : activity = [
        for (final record in snapshot.wallet.settlements)
          SettlementActivity(record),
        for (final withdrawal in snapshot.withdrawals)
          BankWithdrawalActivity(withdrawal),
        for (final entry in snapshot.wallet.cashEntries)
          if (entry.kind == CashEntryKind.deposit) CashDepositActivity(entry),
      ]..sort((a, b) => b.at.compareTo(a.at));

  final List<PayoutActivity> activity;

  int get paidToBank =>
      activity.fold(0, (total, entry) => total + entry.bankPaid);

  int get deductedFromEarnings =>
      activity.fold(0, (total, entry) => total + entry.earningsDeduction);
}

sealed class PayoutActivity {
  const PayoutActivity();

  DateTime get at;
  int get bankPaid => 0;
  int get earningsDeduction => 0;
  bool get hasBankPayout => false;
  bool get hasDebit => earningsDeduction > 0;
}

class SettlementActivity extends PayoutActivity {
  const SettlementActivity(this.record);

  final WeeklySettlement record;

  @override
  DateTime get at => record.paidAt ?? record.cutoff;

  @override
  int get bankPaid =>
      record.status == PayoutStatus.paid ? record.amounts.payout : 0;

  @override
  int get earningsDeduction =>
      record.amounts.cashOffset + record.amounts.adjustmentOffset;

  @override
  bool get hasBankPayout => record.amounts.payout > 0;
}

class BankWithdrawalActivity extends PayoutActivity {
  const BankWithdrawalActivity(this.withdrawal);

  final WalletWithdrawal withdrawal;

  @override
  DateTime get at => withdrawal.at;

  @override
  int get bankPaid => withdrawal.amount;

  @override
  bool get hasBankPayout => true;
}

class CashDepositActivity extends PayoutActivity {
  const CashDepositActivity(this.entry);

  final CashLedgerEntry entry;

  @override
  DateTime get at => entry.at;

  @override
  bool get hasDebit => true;
}
