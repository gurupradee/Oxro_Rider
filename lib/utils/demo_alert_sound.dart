import '../data/alert_preferences.dart';
import 'demo_alert_sound_native.dart'
    if (dart.library.js_interop) 'demo_alert_sound_web.dart' as platform;

/// Called only for a fresh local order offer (or an explicit settings preview).
/// A failed preference read must not interrupt the existing offer UI.
Future<void> playDemoOrderAlertSound() async {
  var mode = OrderAlertMode.soundAndVibration;
  try {
    mode = await AlertPreferences().load();
  } catch (_) {
    // Retain the original default if local preferences are unavailable.
  }
  try {
    await platform.playDemoAlert(sound: mode.sound, vibration: mode.vibration);
  } catch (_) {
    // The visual order alert remains available if audio/haptics fail.
  }
}
