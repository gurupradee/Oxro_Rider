import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'models.dart';

/// Straight-line radius around the order's saved destination pin, not road km.
const arrivalRadiusMetres = 100.0;
const arrivalMaxAccuracyMetres = 50.0;
const arrivalMaxAge = Duration(seconds: 30);

/// Temporary internal testing policy for debug, profile and release APKs.
/// Do not distribute to live riders while this bypass is enabled.
/// Build with --dart-define=OXRO_STRICT_ARRIVAL=true to restore real GPS checks.
const arrivalTestingBypassEnabled =
    !bool.fromEnvironment('OXRO_STRICT_ARRIVAL', defaultValue: false);


enum ArrivalStatus {
  allowed, outsideRadius, inaccurate, stale, mocked, invalidPin,
  unavailable, serviceDisabled, permissionDenied,
}

class ArrivalResult {
  const ArrivalResult(this.status, {this.distanceMetres});
  final ArrivalStatus status;
  final double? distanceMetres;
  bool get allowed => status == ArrivalStatus.allowed;

  String message(String destination) => switch (status) {
    ArrivalStatus.allowed => 'Arrival verified.',
    ArrivalStatus.outsideRadius => 'You are ${distanceMetres!.ceil()} m from the $destination. Move within 100 m and swipe again.',
    ArrivalStatus.inaccurate => 'Location accuracy is too low. Enable precise location, move to an open area and swipe again.',
    ArrivalStatus.stale => 'Location reading is outdated. Wait for GPS and swipe again.',
    ArrivalStatus.mocked => 'A simulated location was detected. Use your actual device location and retry.',
    ArrivalStatus.invalidPin => 'The $destination map pin is unavailable. Use Help to report the issue.',
    ArrivalStatus.serviceDisabled => 'Turn on location (GPS) and swipe again.',
    ArrivalStatus.permissionDenied => 'Allow precise location for OXRO in device or browser settings and retry.',
    ArrivalStatus.unavailable => 'Unable to read your current location. Check location access and swipe again.',
  };
}

bool _validPoint(GeoPoint p) => p.latitude.isFinite && p.longitude.isFinite &&
    p.latitude >= -90 && p.latitude <= 90 && p.longitude >= -180 && p.longitude <= 180;

GeoPoint? arrivalTarget(DeliveryOrder order, DeliveryStage stage) => switch (stage) {
  DeliveryStage.toPickup => order.pickupPoint,
  DeliveryStage.toCustomer => order.dropPoint,
  _ => null,
};

/// Policy is separated from the device probe to allow deterministic unit tests.
ArrivalResult evaluateArrival({required GeoPoint? target, required GeoPoint position,
  required double accuracyMetres, required DateTime measuredAt,
  required DateTime now, bool isMocked = false}) {
  if (target == null || !_validPoint(target)) return const ArrivalResult(ArrivalStatus.invalidPin);
  if (isMocked) return const ArrivalResult(ArrivalStatus.mocked);
  if (!_validPoint(position)) return const ArrivalResult(ArrivalStatus.unavailable);
  final age = now.difference(measuredAt);
  if (age > arrivalMaxAge || age < const Duration(seconds: -5)) {
    return const ArrivalResult(ArrivalStatus.stale);
  }
  if (!accuracyMetres.isFinite || accuracyMetres <= 0 || accuracyMetres > arrivalMaxAccuracyMetres) {
    return const ArrivalResult(ArrivalStatus.inaccurate);
  }
  final distance = Geolocator.distanceBetween(position.latitude, position.longitude, target.latitude, target.longitude);
  if (!distance.isFinite || distance < 0) return const ArrivalResult(ArrivalStatus.unavailable);
  return ArrivalResult(distance <= arrivalRadiusMetres ? ArrivalStatus.allowed : ArrivalStatus.outsideRadius,
    distanceMetres: distance);
}

/// Read only on an explicit arrival swipe. Never store the rider's coordinates.
class ArrivalVerifier {
  const ArrivalVerifier();

  Future<ArrivalResult> verify(GeoPoint? target) async {
    // Permit the existing demo delivery flow without a real location fix.
    // Keep all normal repository/stage checks in DeliveryFlow unchanged.
    if (arrivalTestingBypassEnabled) {
      if (kDebugMode) {
        debugPrint('OXRO: arrival GPS check bypassed for internal testing.');
      }
      return const ArrivalResult(ArrivalStatus.allowed);
    }
    if (target == null || !_validPoint(target)) return const ArrivalResult(ArrivalStatus.invalidPin);
    try {
      // Browser permission introspection is not supported by every browser.
      // getCurrentPosition itself will ask for permission if necessary on web.
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled().timeout(const Duration(seconds: 4))) {
          return const ArrivalResult(ArrivalStatus.serviceDisabled);
        }
        var permission = await Geolocator.checkPermission().timeout(const Duration(seconds: 4));
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission().timeout(const Duration(seconds: 30));
        }
        if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
          return const ArrivalResult(ArrivalStatus.permissionDenied);
        }
      }
      final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 12),
      )).timeout(const Duration(seconds: 15));
      return evaluateArrival(target: target,
        position: GeoPoint(position.latitude, position.longitude),
        accuracyMetres: position.accuracy, measuredAt: position.timestamp,
        now: DateTime.now(), isMocked: position.isMocked);
    } on PermissionDeniedException {
      return const ArrivalResult(ArrivalStatus.permissionDenied);
    } on LocationServiceDisabledException {
      return const ArrivalResult(ArrivalStatus.serviceDisabled);
    } on TimeoutException {
      return const ArrivalResult(ArrivalStatus.unavailable);
    } catch (_) {
      return const ArrivalResult(ArrivalStatus.unavailable);
    }
  }
}
