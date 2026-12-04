import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/data/arrival_verification.dart';
import 'package:oxro_partner/data/models.dart';

void main() {
  test('internal testing arrival bypass does not require a device or destination pin', () async {
    final result = await const ArrivalVerifier().verify(null);
    expect(result.status, arrivalTestingBypassEnabled
        ? ArrivalStatus.allowed : ArrivalStatus.invalidPin);
  });
  final now = DateTime.utc(2026, 11, 27, 8);
  const pin = GeoPoint(11.22007, 78.16804);
  ArrivalResult check({GeoPoint? target = pin, GeoPoint point = pin,
    double accuracy = 12, DateTime? time, bool mocked = false}) => evaluateArrival(
    target: target, position: point, accuracyMetres: accuracy,
    measuredAt: time ?? now, now: now, isMocked: mocked);

  test('same point and nearby point pass', () {
    expect(check().allowed, isTrue);
    expect(check(point: const GeoPoint(11.22080, 78.16804)).allowed, isTrue);
  });
  test('outside 100 metres is rejected', () {
    final result = check(point: const GeoPoint(11.22100, 78.16804));
    expect(result.status, ArrivalStatus.outsideRadius);
    expect(result.distanceMetres, greaterThan(100));
  });
  test('invalid and missing map pins fail closed', () {
    expect(check(target: null).status, ArrivalStatus.invalidPin);
    expect(check(target: const GeoPoint(100, 78)).status, ArrivalStatus.invalidPin);
    expect(check(point: const GeoPoint(11, 181)).status, ArrivalStatus.unavailable);
  });
  test('inaccurate, stale and simulated readings cannot confirm arrival', () {
    expect(check(accuracy: 50).allowed, isTrue);
    expect(check(accuracy: 51).status, ArrivalStatus.inaccurate);
    expect(check(accuracy: 0).status, ArrivalStatus.inaccurate);
    expect(check(accuracy: double.nan).status, ArrivalStatus.inaccurate);
    expect(check(time: now.subtract(const Duration(seconds: 31))).status, ArrivalStatus.stale);
    expect(check(time: now.add(const Duration(seconds: 6))).status, ArrivalStatus.stale);
    expect(check(mocked: true).status, ArrivalStatus.mocked);
  });
}
