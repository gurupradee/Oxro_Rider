import 'models.dart';

/// Read-only statistics. Never modifies the wallet or delivery records.
class RiderProgress {
  RiderProgress(PartnerSnapshot state, DateTime now, {int? days}) {
    final end = now.toUtc();
    final start = days == null ? null : walletDay(now)
        .subtract(const Duration(hours: 5, minutes: 30))
        .subtract(Duration(days: days - 1));
    bool within(DateTime at) => !at.isAfter(end) &&
        (start == null || !at.isBefore(start));
    final completedById = <String, OrderReceipt>{};
    for (final receipt in state.receipts) {
      if (!receipt.isSample && within(receipt.completedAt)) {
        completedById.putIfAbsent(receipt.id, () => receipt);
      }
    }
    completed = completedById.length;
    distance = completedById.values.fold<double>(0, (sum, r) => sum + r.distance);
    final cancelledIds = state.cancelledDeliveries
        .where((r) => within(r.at) && !completedById.containsKey(r.orderId))
        .map((r) => r.orderId).toSet();
    cancelled = cancelledIds.length;
    rejected = state.incentiveRejections.where(within).length;
    // Merge overlapping intervals so records cannot double-count online time.
    final sessions = [...state.incentiveSessions];
    final active = state.session;
    if (active != null) {
      sessions.add(IncentiveSession(active.startedAt,
          active.startedAt.add(active.elapsedAt(now))));
    }
    final intervals = <IncentiveSession>[];
    for (final s in sessions) {
      final a = start != null && s.start.isBefore(start) ? start : s.start;
      final b = s.end.isAfter(end) ? end : s.end;
      if (b.isAfter(a)) intervals.add(IncentiveSession(a, b));
    }
    intervals.sort((a, b) => a.start.compareTo(b.start));
    DateTime? through;
    for (final s in intervals) {
      final a = through != null && through.isAfter(s.start) ? through : s.start;
      if (s.end.isAfter(a)) online += s.end.difference(a);
      if (through == null || s.end.isAfter(through)) through = s.end;
    }
  }
  late final int completed, cancelled, rejected;
  late final double distance;
  Duration online = Duration.zero;
  int get outcomes => completed + cancelled;
  double? get completionRate => outcomes == 0 ? null : completed / outcomes;
  double? get cancellationRate => outcomes == 0 ? null : cancelled / outcomes;
  String get onlineLabel => '${online.inHours}h ${online.inMinutes % 60}m';
}

class RiderLevel {
  const RiderLevel(this.name, this.target);
  final String name;
  final int target;
  static const all = [RiderLevel('Bronze', 0), RiderLevel('Silver', 50),
    RiderLevel('Gold', 150), RiderLevel('Platinum', 500)];
  static RiderLevel forCount(int count) => all.lastWhere((l) => count >= l.target,
      orElse: () => all.first);
  static RiderLevel? nextFor(int count) => all.where((l) => count < l.target).firstOrNull;
}
