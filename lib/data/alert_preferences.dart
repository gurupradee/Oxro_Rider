import 'package:shared_preferences/shared_preferences.dart';

/// Device-local preference; never changes delivery availability or offer logic.
enum OrderAlertMode {
  soundAndVibration('Sound & vibration', true, true),
  soundOnly('Sound only', true, false),
  vibrationOnly('Vibration only', false, true),
  silent('Silent', false, false);

  const OrderAlertMode(this.label, this.sound, this.vibration);
  final String label;
  final bool sound, vibration;

  static OrderAlertMode fromStored(String? value) => values.firstWhere(
    (mode) => mode.name == value,
    orElse: () => soundAndVibration,
  );
}

class AlertPreferences {
  AlertPreferences({SharedPreferencesAsync? preferences})
      : _prefs = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _prefs;
  static const _key = 'oxro-order-alert-mode-v1';

  Future<OrderAlertMode> load() async {
    final value = await _prefs.getString(_key);
    return OrderAlertMode.fromStored(value);
  }

  Future<void> save(OrderAlertMode mode) => _prefs.setString(_key, mode.name);
}
