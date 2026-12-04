/// City tier must be supplied by dispatch/zone configuration, not the rider.
enum CityTier {
  tier1('Tier 1', 15000),
  tier2('Tier 2', 12000);

  const CityTier(this.label, this.maxDistanceMeters);
  final String label;
  final int maxDistanceMeters;

  bool allowsDistance(int meters) => meters >= 0 && meters <= maxDistanceMeters;
}

/// Distance means restaurant-to-customer road distance, not rider-to-pickup.
class DeliveryFarePolicy {
  const DeliveryFarePolicy._();

  static int distancePay(int meters, CityTier tier) {
    if (!tier.allowsDistance(meters)) {
      throw ArgumentError.value(meters, 'distanceMeters',
          'Outside the ${tier.label} delivery distance limit.');
    }
    final startedKm = (meters + 999) ~/ 1000;
    if (tier == CityTier.tier2) {
      // Existing demo fare only. No new Tier 2 rate card was supplied.
      return startedKm <= 2 ? 25 : 25 + 8 * (startedKm - 2);
    }
    if (meters <= 2000) return 25;
    if (meters <= 3000) return 33;
    if (meters <= 4000) return 41;
    if (meters <= 5000) return 49;
    if (meters <= 6000) return 57;
    if (meters <= 7000) return 65;
    if (meters <= 9000) return 73;
    return 73 + 8 * ((meters - 9000 + 999) ~/ 1000);
  }
}

enum OrderIncentive {
  peak('Peak bonus', 10),
  rain('Rain bonus', 15),
  lateNight('Late-night bonus', 15);

  const OrderIncentive(this.label, this.amount);

  final String label;
  final int amount;
}

/// The quoted rider amounts in whole rupees. An accepted order retains its
/// quote through completion and settlement, even when rates change later.
class OrderPay {
  const OrderPay({
    required this.distanceMeters,
    required this.distancePay,
    this.cityTier,
    this.incentiveLabel,
    this.incentivePay = 0,
    this.tip = 0,
  });

  factory OrderPay.quote({
    required int distanceMeters,
    required CityTier cityTier,
    OrderIncentive? incentive,
    int tip = 0,
  }) {
    if (distanceMeters < 0 || tip < 0) {
      throw ArgumentError('Distance and tip must be non-negative.');
    }
    return OrderPay(
      distanceMeters: distanceMeters,
      distancePay: DeliveryFarePolicy.distancePay(distanceMeters, cityTier),
      cityTier: cityTier,
      incentiveLabel: incentive?.label,
      incentivePay: incentive?.amount ?? 0,
      tip: tip,
    );
  }

  final int distanceMeters;
  final int distancePay;
  // Null for historical quotes saved before city tiers were introduced.
  final CityTier? cityTier;
  final String? incentiveLabel;
  final int incentivePay;
  final int tip;

  int get total => distancePay + incentivePay + tip;

  String get distanceLabel {
    final km = (distanceMeters / 1000).toStringAsFixed(3);
    return '${km.replaceFirst(RegExp(r'\.?0+$'), '')} km';
  }

  factory OrderPay.fromJson(Map<String, dynamic> json) => OrderPay(
    distanceMeters: json['distance_meters'] as int,
    distancePay: json['distance_pay'] as int,
    cityTier: CityTier.values.where((tier) => tier.name == json['city_tier']).firstOrNull,
    incentiveLabel: json['incentive_label'] as String?,
    incentivePay: json['incentive_pay'] as int,
    tip: json['tip'] as int,
  );

  Map<String, Object> toJson() => {
    'distance_meters': distanceMeters,
    'distance_pay': distancePay,
    if (cityTier case final tier?) 'city_tier': tier.name,
    if (incentiveLabel case final label?) 'incentive_label': label,
    'incentive_pay': incentivePay,
    'tip': tip,
  };
}
