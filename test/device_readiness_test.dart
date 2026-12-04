import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/data/device_readiness.dart';

DeviceReadiness sample({bool internet = true, LocationReadiness location = LocationReadiness.ready,
  int? battery = 15, bool required = true}) => DeviceReadiness(
    internet: internet, location: location, batteryPercent: battery, batteryRequired: required);

void main() {
  test('15 percent is allowed; all lower values are blocked', () {
    for (var level = 0; level < 15; level++) {
      expect(sample(battery: level).ready, isFalse);
    }
    expect(sample(battery: 15).ready, isTrue);
    expect(sample(battery: 100).ready, isTrue);
  });
  test('internet, GPS service and permission must all be ready', () {
    expect(sample(internet: false).ready, isFalse);
    for (final location in LocationReadiness.values.where((value) => value != LocationReadiness.ready)) {
      expect(sample(location: location).ready, isFalse);
    }
    expect(sample(internet: false, location: LocationReadiness.disabled, battery: 9).problems.length, 3);
  });
  test('unavailable phone battery blocks; desktop/web unavailable battery is not a fake reading', () {
    expect(sample(battery: null).ready, isFalse);
    expect(sample(battery: null, required: false).ready, isTrue);
    expect(sample(battery: 14, required: false).ready, isFalse);
  });
  test('passive notice only once per known low-battery episode', () {
    final gate = LowBatteryNoticeGate();
    expect(gate.observe(sample(battery: 15)), isFalse);
    expect(gate.observe(sample(battery: 14)), isTrue);
    expect(gate.observe(sample(battery: 10)), isFalse);
    expect(gate.observe(sample(battery: null)), isFalse);
    expect(gate.observe(sample(battery: 9)), isFalse);
    expect(gate.observe(sample(battery: 15)), isFalse);
    expect(gate.observe(sample(battery: 14)), isTrue);
  });
  test('explicit retry can repeat low battery notice, never GPS or internet alone', () {
    final gate = LowBatteryNoticeGate();
    expect(gate.observe(sample(internet: false, battery: 20), explicitAttempt: true), isFalse);
    expect(gate.observe(sample(location: LocationReadiness.disabled, battery: 20)), isFalse);
    expect(gate.observe(sample(battery: 14)), isTrue);
    expect(gate.observe(sample(battery: 14), explicitAttempt: true), isTrue);
    expect(gate.observe(sample(battery: null), explicitAttempt: true), isFalse);
  });
}
