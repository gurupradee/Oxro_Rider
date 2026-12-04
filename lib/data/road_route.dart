import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart';

/// Public OSRM is restricted to non-commercial, light testing. Never use it
/// in release builds. Set OXRO_ROUTING_URL to your own HTTPS OSRM base URL.
const _configuredUrl = String.fromEnvironment('OXRO_ROUTING_URL');
const _enableDemo = bool.fromEnvironment('OXRO_ENABLE_OSRM_DEMO');
const _demoUrl = 'https://router.project-osrm.org';

class RoadRouteService {
  const RoadRouteService();

  Uri? get base {
    final raw = _configuredUrl.isNotEmpty ? _configuredUrl :
        (!kReleaseMode && _enableDemo ? _demoUrl : '');
    final url = Uri.tryParse(raw);
    if (url == null || url.scheme != 'https' || url.host.isEmpty ||
        url.userInfo.isNotEmpty || url.hasQuery || url.hasFragment) return null;
    if (_isPublic(url) && (kReleaseMode || !_enableDemo)) return null;
    return url;
  }

  static bool _isPublic(Uri uri) => const {
    'router.project-osrm.org', 'routing.openstreetmap.de',
  }.contains(uri.host.toLowerCase());

  bool get demo => base != null && _isPublic(base!);

  Future<RoadRoute> route(LatLng origin, LatLng destination) async {
    final endpoint = base;
    if (endpoint == null) throw StateError('Routing server not configured');
    if (!validRoutePoint(origin) || !validRoutePoint(destination)) {
      throw const FormatException('Invalid route point');
    }
    String coordinate(LatLng p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}';
    final path = endpoint.path.replaceFirst(RegExp(r'/+$'), '');
    final uri = endpoint.replace(path: '$path/route/v1/driving/${coordinate(origin)};${coordinate(destination)}',
      queryParameters: {'overview': 'full', 'geometries': 'geojson',
        'steps': 'false', 'alternatives': 'false', 'generate_hints': 'false'});
    final client = http.Client();
    try {
      final response = await client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw StateError('Routing unavailable');
      return RoadRoute.fromJson(jsonDecode(response.body));
    } finally {
      client.close();
    }
  }
}

bool validRoutePoint(LatLng p) => p.latitude.isFinite && p.longitude.isFinite &&
    p.latitude.abs() <= 90 && p.longitude.abs() <= 180;

double routeDistance(LatLng a, LatLng b) => Geolocator.distanceBetween(
    a.latitude, a.longitude, b.latitude, b.longitude);

/// Refresh after meaningful movement; limit requests even after failure.
bool shouldRefreshRoute({required DateTime now, required DateTime? lastAttempt,
  required LatLng current, required LatLng? previousOrigin, required bool hasRoute}) {
  if (lastAttempt != null && now.difference(lastAttempt) < const Duration(seconds: 30)) return false;
  return !hasRoute || previousOrigin == null || routeDistance(current, previousOrigin) >= 80;
}

class RoadRoute {
  const RoadRoute({required this.points, required this.metres, required this.seconds});
  final List<LatLng> points;
  final double metres;
  final double seconds;
  String get distanceLabel => metres < 1000 ? '${metres.round()} m' : '${(metres / 1000).toStringAsFixed(1)} km';
  String get etaLabel => '${(seconds / 60).ceil()} min';

  factory RoadRoute.fromJson(Object? raw) {
    if (raw is! Map || raw['code'] != 'Ok' || raw['routes'] is! List || (raw['routes'] as List).isEmpty) {
      throw const FormatException('No road route');
    }
    final first = (raw['routes'] as List).first;
    if (first is! Map) throw const FormatException('Invalid route');
    final distance = first['distance'];
    final duration = first['duration'];
    final geometry = first['geometry'];
    if (distance is! num || duration is! num || !distance.isFinite || !duration.isFinite ||
        distance < 0 || duration < 0 || geometry is! Map || geometry['type'] != 'LineString' || geometry['coordinates'] is! List) {
      throw const FormatException('Invalid road metrics');
    }
    final points = <LatLng>[];
    for (final pair in geometry['coordinates'] as List) {
      if (pair is! List || pair.length < 2 || pair[0] is! num || pair[1] is! num) {
        throw const FormatException('Invalid road geometry');
      }
      final lat = (pair[1] as num).toDouble();
      final lng = (pair[0] as num).toDouble();
      if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) {
        throw const FormatException('Invalid road geometry');
      }
      final p = LatLng(lat, lng);
      points.add(p);
    }
    if (points.length < 2) throw const FormatException('Incomplete road geometry');
    return RoadRoute(points: List.unmodifiable(points), metres: distance.toDouble(), seconds: duration.toDouble());
  }
}
