import 'models.dart';

/// UI-only preview. Never use client time or counts to authorize payment.
class DemoDailyIncentives {
  const DemoDailyIncentives({required this.completed, required this.now});
  factory DemoDailyIncentives.fromSnapshot(PartnerSnapshot snapshot, DateTime now) =>
      DemoDailyIncentives(completed: snapshot.receipts.where((receipt) =>
        !receipt.isSample && !receipt.completedAt.isAfter(now) &&
        walletDay(receipt.completedAt) == walletDay(now),
      ).map((receipt) => receipt.id).toSet().length, now: now);
  final int completed;
  final DateTime now;
  int get hour => walletIst(now).hour;
  bool get peakActive => (hour >= 12 && hour < 15) || (hour >= 19 && hour < 22);
  bool get lateActive => hour >= 22 || hour < 6;
  int get bonus => completed >= 20 ? 150 : completed >= 10 ? 50 : 0;
  int get nextTarget => completed < 10 ? 10 : 20;
  int get nextReward => completed < 10 ? 50 : 150;
  bool get allReached => completed >= 20;
  int get remaining => allReached ? 0 : nextTarget - completed;
}
