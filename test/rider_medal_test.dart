import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/ui/rider_medal.dart';

void main() {
  test('Medal celebration is limited to the first delivery and level thresholds', () {
    expect(medalAtDeliveryCount(0), isNull);
    expect(medalAtDeliveryCount(1)?.name, 'Bronze');
    expect(medalAtDeliveryCount(2), isNull);
    expect(medalAtDeliveryCount(49), isNull);
    expect(medalAtDeliveryCount(50)?.name, 'Silver');
    expect(medalAtDeliveryCount(51), isNull);
    expect(medalAtDeliveryCount(150)?.name, 'Gold');
    expect(medalAtDeliveryCount(500)?.name, 'Platinum');
    expect(medalAtDeliveryCount(501), isNull);
  });
}
