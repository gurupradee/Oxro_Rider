import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

const minimumDutyBattery = 15;

enum LocationReadiness { ready, disabled, permissionRequired, permissionBlocked, unavailable }

/// Device-side checks only: no coordinates are collected or persisted.
@immutable
class DeviceReadiness {
  const DeviceReadiness({required this.internet, required this.location,
    required this.batteryPercent, required this.batteryRequired});

  final bool internet;
  final LocationReadiness location;
  final int? batteryPercent;
  final bool batteryRequired;

  List<String> get problems => [
    if (!internet) 'No internet access. Check mobile data or Wi-Fi.',
    if (location != LocationReadiness.ready)
      switch (location) {
        LocationReadiness.disabled => 'Turn on location (GPS) in device settings.',
        LocationReadiness.permissionRequired => 'Allow location permission for OXRO.',
        LocationReadiness.permissionBlocked => 'Allow OXRO location access in app settings.',
        LocationReadiness.unavailable => 'Location status unavailable. Check device or browser settings.',
        LocationReadiness.ready => '',
      },
    if (batteryPercent != null && batteryPercent! < minimumDutyBattery)
      'Battery $batteryPercent%. Charge to at least $minimumDutyBattery% to receive orders.',
    if (batteryPercent == null && batteryRequired)
      'Unable to read battery level. Check again on your phone.',
  ];

  bool get lowBattery => batteryPercent != null && batteryPercent! < minimumDutyBattery;
  bool get ready => problems.isEmpty;
}

/// One passive notice per low-battery episode; a blocked user action may
/// request another notice. Unknown readings do not reset an episode.
class LowBatteryNoticeGate {
  bool _lowEpisode = false;

  bool observe(DeviceReadiness reading, {bool explicitAttempt = false}) {
    if (reading.batteryPercent == null) return false;
    if (!reading.lowBattery) {
      _lowEpisode = false;
      return false;
    }
    final show = !_lowEpisode || explicitAttempt;
    _lowEpisode = true;
    return show;
  }
}

/// Injectable probe so policy tests do not need platform channels.
class DeviceReadinessProbe {
  const DeviceReadinessProbe();

  bool get requiresBattery => !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  Future<DeviceReadiness> read({bool requestPermission = false}) async {
    // Start independent checks together, not serially.
    final internet = _internet();
    final battery = _battery();
    final location = _location(requestPermission);
    return DeviceReadiness(internet: await internet, location: await location,
      batteryPercent: await battery, batteryRequired: requiresBattery);
  }

  Future<bool> _internet() async {
    try {
      return await InternetConnection().hasInternetAccess.timeout(const Duration(seconds: 7));
    } catch (_) { return false; }
  }

  Future<int?> _battery() async {
    try {
      final level = await Battery().batteryLevel.timeout(const Duration(seconds: 4));
      return level >= 0 && level <= 100 ? level : null;
    } catch (_) { return null; }
  }

  Future<LocationReadiness> _location(bool requestPermission) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled().timeout(const Duration(seconds: 4))) {
        return LocationReadiness.disabled;
      }
      var permission = await Geolocator.checkPermission().timeout(const Duration(seconds: 4));
      if (requestPermission && permission == LocationPermission.denied) {
        // Only a user-initiated action may open a permission prompt.
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) return LocationReadiness.permissionBlocked;
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        return LocationReadiness.ready;
      }
      return LocationReadiness.permissionRequired;
    } catch (_) { return LocationReadiness.unavailable; }
  }
}
