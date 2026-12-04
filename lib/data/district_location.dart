import 'dart:convert';
import 'dart:math' as math;

import 'tamil_nadu_district_boundaries.dart';

const districtDataSource =
    'https://www.geoboundaries.org/api/current/gbOpen/IND/ADM2/';
const _metresPerDegree = 111195.0;
// Allow for the simplified boundary data as well as the device accuracy radius.
const _boundaryMarginMetres = 250.0;

final _districts =
    (jsonDecode(tamilNaduDistrictBoundaries) as Map<String, dynamic>).map(
      (name, value) =>
          MapEntry(name, _DistrictGeometry.fromJson(value as List)),
    );

/// Returns a single district only when the reported location falls inside its
/// boundary and the accuracy radius stays clear of that district's border.
String? tamilNaduDistrictAt({
  required double latitude,
  required double longitude,
  required double accuracyMetres,
}) {
  if (!latitude.isFinite ||
      !longitude.isFinite ||
      !accuracyMetres.isFinite ||
      accuracyMetres <= 0) {
    return null;
  }

  final longitudeScale = _metresPerDegree * math.cos(latitude * math.pi / 180);
  final radius = accuracyMetres + _boundaryMarginMetres;
  String? match;
  for (final entry in _districts.entries) {
    final district = entry.value;
    if (!district.coversBounds(longitude, latitude)) continue;

    for (final polygon in district.polygons) {
      if (!_insideRing(polygon.first, longitude, latitude) ||
          polygon
              .skip(1)
              .any((ring) => _insideRing(ring, longitude, latitude))) {
        continue;
      }
      if (match != null && match != entry.key) return null;
      if (polygon.any(
        (ring) => _nearRing(ring, longitude, latitude, longitudeScale, radius),
      )) {
        return null;
      }
      match = entry.key;
      break;
    }
  }
  return match;
}

typedef _Point = (double longitude, double latitude);
typedef _Ring = List<_Point>;
typedef _Polygon = List<_Ring>;

class _DistrictGeometry {
  _DistrictGeometry.fromJson(List json)
    : bounds = (json[0] as List).cast<num>(),
      polygons = [
        for (final polygon in json[1] as List)
          [
            for (final ring in polygon as List)
              [
                for (final point in ring as List)
                  ((point[0] as num).toDouble(), (point[1] as num).toDouble()),
              ],
          ],
      ];

  final List<num> bounds;
  final List<_Polygon> polygons;

  bool coversBounds(double lng, double lat) =>
      lng >= bounds[0] &&
      lat >= bounds[1] &&
      lng <= bounds[2] &&
      lat <= bounds[3];
}

bool _insideRing(_Ring ring, double lng, double lat) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final (ax, ay) = ring[j];
    final (bx, by) = ring[i];
    if ((ay > lat) != (by > lat) &&
        lng < (bx - ax) * (lat - ay) / (by - ay) + ax) {
      inside = !inside;
    }
  }
  return inside;
}

bool _nearRing(
  _Ring ring,
  double lng,
  double lat,
  double longitudeScale,
  double radius,
) {
  final radiusSquared = radius * radius;
  for (var i = 1; i < ring.length; i++) {
    final (ax, ay) = ring[i - 1];
    final (bx, by) = ring[i];
    final x = (ax - lng) * longitudeScale;
    final y = (ay - lat) * _metresPerDegree;
    final dx = (bx - ax) * longitudeScale;
    final dy = (by - ay) * _metresPerDegree;
    final lengthSquared = dx * dx + dy * dy;
    final t = lengthSquared == 0
        ? 0.0
        : (-(x * dx + y * dy) / lengthSquared).clamp(0.0, 1.0);
    final nearestX = x + dx * t;
    final nearestY = y + dy * t;
    if (nearestX * nearestX + nearestY * nearestY <= radiusSquared) return true;
  }
  return false;
}
