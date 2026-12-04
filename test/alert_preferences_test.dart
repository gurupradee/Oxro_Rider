import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/data/alert_preferences.dart';

void main() {
  test('Existing installations keep the original alert mode', () {
    expect(OrderAlertMode.fromStored(null), OrderAlertMode.soundAndVibration);
    expect(OrderAlertMode.fromStored('unknown'), OrderAlertMode.soundAndVibration);
  });
  test('All persisted modes round-trip', () {
    for (final mode in OrderAlertMode.values) {
      expect(OrderAlertMode.fromStored(mode.name), mode);
    }
  });
  test('Independent feedback flags are consistent', () {
    expect(OrderAlertMode.soundAndVibration.sound, isTrue);
    expect(OrderAlertMode.soundAndVibration.vibration, isTrue);
    expect(OrderAlertMode.soundOnly.sound, isTrue);
    expect(OrderAlertMode.soundOnly.vibration, isFalse);
    expect(OrderAlertMode.vibrationOnly.sound, isFalse);
    expect(OrderAlertMode.vibrationOnly.vibration, isTrue);
    expect(OrderAlertMode.silent.sound, isFalse);
    expect(OrderAlertMode.silent.vibration, isFalse);
  });
}
