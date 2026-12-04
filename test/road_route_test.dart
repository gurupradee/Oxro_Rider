import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:oxro_partner/data/road_route.dart';

void main() {
  Map<String, Object> fixture() => {
    'code': 'Ok', 'routes': [
      {'distance': 2400, 'duration': 420, 'geometry': {
        'type': 'LineString', 'coordinates': [[78.17, 11.22], [78.18, 11.23]],
      }},
    ],
  };
  test('reads GeoJSON longitude/latitude and road metrics', () {
    final route = RoadRoute.fromJson(fixture());
    expect(route.points.first.latitude, 11.22);
    expect(route.points.first.longitude, 78.17);
    expect(route.distanceLabel, '2.4 km');
    expect(route.etaLabel, '7 min');
  });
  test('rejects missing route, malformed and invalid coordinates', () {
    expect(() => RoadRoute.fromJson({'code': 'NoRoute'}), throwsFormatException);
    expect(() => RoadRoute.fromJson({'code': 'Ok', 'routes': []}), throwsFormatException);
    final bad = {'code': 'Ok', 'routes': [
      {'distance': 1, 'duration': 2, 'geometry': {'type': 'LineString', 'coordinates': [[78, 999], [78, 11]]}},
    ]};
    expect(() => RoadRoute.fromJson(bad), throwsFormatException);
  });
  test('route refresh rate limits requests including failures', () {
    final now = DateTime(2026, 11, 27, 12);
    const p = LatLng(11.22, 78.17);
    expect(shouldRefreshRoute(now: now, lastAttempt: now.subtract(const Duration(seconds: 29)), current: p,
      previousOrigin: null, hasRoute: false), isFalse);
    expect(shouldRefreshRoute(now: now, lastAttempt: now.subtract(const Duration(seconds: 30)), current: p,
      previousOrigin: null, hasRoute: false), isTrue);
    expect(shouldRefreshRoute(now: now, lastAttempt: now.subtract(const Duration(seconds: 40)), current: p,
      previousOrigin: p, hasRoute: true), isFalse);
    expect(shouldRefreshRoute(now: now, lastAttempt: now.subtract(const Duration(seconds: 40)), current: const LatLng(11.23, 78.17),
      previousOrigin: p, hasRoute: true), isTrue);
  });
}
