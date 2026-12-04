import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// Internal testing only. Never use client weather as evidence for wallet credits.
class DemoWeatherReading {
  const DemoWeatherReading({required this.temperature, required this.rain,
    required this.showers, required this.code, required this.validAt,
    required this.fetchedAt});
  final double temperature, rain, showers;
  final int code;
  final DateTime validAt, fetchedAt;
  bool get severe => const {65, 67, 82, 95, 96, 99}.contains(code);
  bool get raining => rain > 0 || showers > 0 ||
      const {51,53,55,56,57,61,63,65,66,67,80,81,82,95,96,99}.contains(code);
  bool freshAt(DateTime now) => now.difference(fetchedAt) < const Duration(minutes: 20) &&
      now.difference(validAt).abs() <= const Duration(minutes: 30);
  bool get eligible => raining && !severe;

  factory DemoWeatherReading.parse(Object? json, DateTime now) {
    if (json is! Map || json['current'] is! Map) throw const FormatException('Weather response');
    final current = json['current'] as Map;
    double number(String key) {
      final value = current[key];
      if (value is! num || !value.isFinite) throw const FormatException('Missing weather value');
      return value.toDouble();
    }
    final reading = DemoWeatherReading(temperature: number('temperature_2m'),
      rain: number('rain'), showers: number('showers'), code: number('weather_code').toInt(),
      validAt: DateTime.fromMillisecondsSinceEpoch((number('time') * 1000).round(), isUtc: true), fetchedAt: now);
    if (reading.rain < 0 || reading.showers < 0 || !reading.freshAt(now)) {
      throw const FormatException('Stale or invalid weather');
    }
    return reading;
  }
}

enum DemoWeatherStatus { off, loading, ready, permission, gps, unavailable }

class DemoWeather extends ChangeNotifier {
  DemoWeather._();
  static final instance = DemoWeather._();
  bool enabled = false;
  bool _busy = false;
  int _generation = 0;
  DateTime? _lastAttempt;
  DemoWeatherStatus status = DemoWeatherStatus.off;
  DemoWeatherReading? _reading;
  DemoWeatherReading? get reading {
    final value = _reading;
    return enabled && value != null && value.freshAt(DateTime.now()) ? value : null;
  }
  void disable() {
    enabled = false;
    _generation++;
    _reading = null;
    _lastAttempt = null;
    status = DemoWeatherStatus.off;
    notifyListeners();
  }
  Future<void> enable() async {
    enabled = true;
    await refresh(interactive: true);
  }
  Future<void> refresh({bool interactive = false}) async {
    if (!enabled || _busy) return;
    final now = DateTime.now();
    final last = _lastAttempt;
    if (last != null && now.difference(last) < Duration(seconds: interactive ? 30 : 600)) return;
    _lastAttempt = now;
    final generation = _generation;
    _busy = true;
    status = DemoWeatherStatus.loading;
    _reading = null;
    notifyListeners();
    DemoWeatherStatus result = DemoWeatherStatus.unavailable;
    DemoWeatherReading? next;
    try {
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled().timeout(const Duration(seconds: 4))) {
          result = DemoWeatherStatus.gps;
          return;
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied && interactive) {
          permission = await Geolocator.requestPermission().timeout(const Duration(seconds: 40));
        }
        if (permission != LocationPermission.always && permission != LocationPermission.whileInUse) {
          result = DemoWeatherStatus.permission;
          return;
        }
      }
      final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 15),
      )).timeout(const Duration(seconds: 20));
      if (!enabled || generation != _generation) return;
      if (!position.latitude.isFinite || !position.longitude.isFinite ||
          position.latitude.abs() > 90 || position.longitude.abs() > 180 ||
          !position.accuracy.isFinite || position.accuracy < 0 || position.accuracy > 3000 ||
          DateTime.now().difference(position.timestamp).abs() > const Duration(minutes: 2)) {
        result = DemoWeatherStatus.gps;
        return;
      }
      // Roughly 1 km precision is sufficient for model weather. No GPS persistence.
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': position.latitude.toStringAsFixed(2),
        'longitude': position.longitude.toStringAsFixed(2),
        'current': 'temperature_2m,rain,showers,weather_code',
        'timeformat': 'unixtime', 'timezone': 'GMT', 'forecast_days': '1',
      });
      final client = http.Client();
      try {
        final response = await client.get(uri).timeout(const Duration(seconds: 12));
        if (response.statusCode != 200) throw const FormatException('Weather unavailable');
        next = DemoWeatherReading.parse(jsonDecode(response.body), DateTime.now());
        result = DemoWeatherStatus.ready;
      } finally { client.close(); }
    } on PermissionDeniedException { result = DemoWeatherStatus.permission; }
      on LocationServiceDisabledException { result = DemoWeatherStatus.gps; }
      catch (_) { result = DemoWeatherStatus.unavailable; }
    finally {
      _busy = false;
      if (generation == _generation && enabled) {
        _reading = next;
        status = result;
        notifyListeners();
      } else if (enabled) {
        unawaited(refresh(interactive: true));
      }
    }
  }
}
