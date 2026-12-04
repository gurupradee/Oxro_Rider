enum DailyBonusTier {
  // Legacy values retained to read already-credited wallet history.
  tenDeliveries(10, 50), twentyDeliveries(20, 100),
  part9(9, 155), part13(13, 250),
  full23(23, 480), full31(31, 710), full35(35, 790);

  const DailyBonusTier(this.deliveries, this.credit);
  final int deliveries;
  final int credit;
  static const part = [part9, part13];
  static const full = [full23, full31, full35];
}

class IncentiveSession {
  const IncentiveSession(this.start, this.end);
  final DateTime start, end;
  factory IncentiveSession.fromJson(Map<String, dynamic> json) =>
      IncentiveSession(DateTime.parse(json['start'] as String), DateTime.parse(json['end'] as String));
  Map<String, String> toJson() => {'start': start.toUtc().toIso8601String(), 'end': end.toUtc().toIso8601String()};
  Duration overlap(DateTime from, DateTime to) {
    final a = start.isAfter(from) ? start : from;
    final b = end.isBefore(to) ? end : to;
    return b.isAfter(a) ? b.difference(a) : Duration.zero;
  }
}

class DailyBonusProgress {
  const DailyBonusProgress({required this.completed, required this.credited,
    required this.lunchMinutes, required this.dinnerMinutes,
    required this.cancelled, required this.incomplete, required this.rejected});
  final int completed, credited, lunchMinutes, dinnerMinutes, cancelled, incomplete, rejected;
  bool get rulesMet => cancelled <= 1 && incomplete <= 1 && rejected <= 1;
  bool get partEligible => rulesMet && dinnerMinutes >= 270;
  bool get fullEligible => partEligible && lunchMinutes >= 225;
  List<DailyBonusTier> get preferredTiers => lunchMinutes >= 225 ? DailyBonusTier.full : DailyBonusTier.part;
  DailyBonusTier? get nextTier => nextFor(preferredTiers);
  DailyBonusTier? nextFor(List<DailyBonusTier> tiers) => tiers.where((t) => completed < t.deliveries).firstOrNull;
  DailyBonusTier? reached(List<DailyBonusTier> tiers) => tiers.where((t) => completed >= t.deliveries).lastOrNull;
  DailyBonusTier? get payable => fullEligible && reached(DailyBonusTier.full) != null
      ? reached(DailyBonusTier.full) : partEligible ? reached(DailyBonusTier.part) : null;
}
