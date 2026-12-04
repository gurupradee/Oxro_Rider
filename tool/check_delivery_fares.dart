import '../lib/data/order_pay.dart';

void check(bool ok, String description) {
  if (!ok) throw StateError('FAIL: $description');
  print('PASS: $description');
}

void main() {
  const tier1 = CityTier.tier1;
  const tier2 = CityTier.tier2;
  const cases = <int, int>{
    0: 25, 1999: 25, 2000: 25, 2001: 33, 3000: 33,
    3001: 41, 4000: 41, 4001: 49, 5000: 49, 5001: 57,
    6000: 57, 6001: 65, 7000: 65, 7001: 73, 8000: 73,
    9000: 73, 9001: 81, 10000: 81, 10001: 89, 11000: 89,
    12000: 97, 13000: 105, 14000: 113, 15000: 121,
  };
  for (final entry in cases.entries) {
    check(DeliveryFarePolicy.distancePay(entry.key, tier1) == entry.value,
        'Tier 1 ${entry.key}m = Rs ${entry.value}');
  }
  for (final (tier, meters) in [(tier1, 15001), (tier2, 12001), (tier1, -1)]) {
    check(!tier.allowsDistance(meters), '${tier.label} rejects $meters m');
    var rejected = false;
    try {
      OrderPay.quote(distanceMeters: meters, cityTier: tier);
    } on ArgumentError {
      rejected = true;
    }
    check(rejected, 'Quote rejects out-of-range distance');
  }
  check(tier2.allowsDistance(12000), 'Tier 2 permits exactly 12 km');
  check(DeliveryFarePolicy.distancePay(12000, tier2) == 105,
      'Tier 2 retains legacy demo rate');
  final quote = OrderPay.quote(distanceMeters: 9000, cityTier: tier1,
      incentive: OrderIncentive.peak, tip: 20);
  check(quote.total == 103, 'Bonus and tip remain separate');
  final restored = OrderPay.fromJson(quote.toJson());
  check(restored.total == 103 && restored.cityTier == tier1,
      'Accepted quote round trip');
  final legacy = OrderPay.fromJson({
    'distance_meters': 9000, 'distance_pay': 81, 'incentive_pay': 10, 'tip': 0,
  });
  check(legacy.total == 91 && legacy.cityTier == null,
      'Historical quote is not recalculated');
}
