import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../data/models.dart';
import '../data/road_route.dart';
import '../utils/maps_launcher.dart';
import 'components.dart';
import 'free_rider_map.dart';
import 'oxro_localization.dart';
import 'theme.dart';

class RoutePreview extends StatelessWidget {
  const RoutePreview({
    super.key,
    required this.order,
    this.dropOff = false,
    this.height,
  });

  final DeliveryOrder order;
  final bool dropOff;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final point = dropOff ? order.dropPoint : order.pickupPoint;
    final address = dropOff ? order.dropAddress : order.pickupAddress;
    final destination = point == null
        ? (dropOff ? order.dropMapDestination : order.pickupMapDestination)
        : '${point.latitude},${point.longitude}';
    final mapHeight =
        height ?? (MediaQuery.sizeOf(context).height * .52).clamp(290.0, 460.0);

    return SizedBox(
      width: double.infinity,
      height: mapHeight.toDouble(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (point == null)
              Center(
                child: EmptyPanel(
                  Icons.map_outlined,
                  'Map pin unavailable',
                  address,
                ),
              )
            else
              _DestinationMap(
                key: ValueKey((
                  order.id,
                  dropOff,
                  point.latitude,
                  point.longitude,
                )),
                point: LatLng(point.latitude, point.longitude),
                label: dropOff ? 'Customer drop-off' : 'Restaurant pickup',
                dropOff: dropOff,
              ),
            Positioned(
              bottom: 28,
              right: 10,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Oxro.navy,
                  foregroundColor: Colors.white,
                  fixedSize: const Size.square(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                tooltip: dropOff
                    ? 'Navigate to Customer'
                    : 'Navigate to Restaurant',
                onPressed: () => MapsLauncher.navigateTo(context, destination),
                icon: const Icon(Icons.directions_rounded, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DestinationMap extends StatefulWidget {
  const _DestinationMap({
    super.key,
    required this.point,
    required this.label,
    required this.dropOff,
  });

  final LatLng point;
  final String label;
  final bool dropOff;

  @override
  State<_DestinationMap> createState() => _DestinationMapState();
}

class _DestinationMapState extends State<_DestinationMap>
    with WidgetsBindingObserver {
  static const _routing = RoadRouteService();
  MapLibreMapController? _controller;
  Circle? _rider;
  Line? _line;
  Line? _casing;
  LatLng? _drawnPosition;
  RoadRoute? _drawnRoute;
  bool _follow = false;
  bool _foreground = true,
      _starting = false,
      _paintBusy = false,
      _paintAgain = false;
  bool _routeEnabled = false, _routingBusy = false, _routeError = false;
  bool _locationUnavailable = false,
      _hasFix = false,
      _waitingForAccuracy = false;
  bool _routeNeedsUpdate = false,
      _cameraBusy = false,
      _destinationDrawn = false;
  bool _cameraMovedByUser = false;
  int _mapEpoch = 0, _locationEpoch = 0, _routeEpoch = 0;
  Timer? _tick;
  StreamSubscription<Position>? _positions;
  Position? _position;
  RoadRoute? _route;
  DateTime? _lastAttempt, _lastFollowTime;
  LatLng? _previousOrigin, _lastFollowPoint;

  bool get _visible =>
      mounted && _foreground && (ModalRoute.of(context)?.isCurrent ?? true);

  LatLng? _usablePoint(Position? position) {
    if (position == null ||
        position.isMocked ||
        !position.accuracy.isFinite ||
        position.accuracy <= 0 ||
        position.accuracy > 100)
      return null;
    final age = DateTime.now().difference(position.timestamp);
    if (age > const Duration(seconds: 30) ||
        age < const Duration(seconds: -5)) {
      return null;
    }
    final lat = position.latitude;
    final lng = position.longitude;
    if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) {
      return null;
    }
    return LatLng(lat, lng);
  }

  LatLng? get _current => _usablePoint(_position);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (!FreeRiderMap.isSupported) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_startLocation());
    });
    _tick = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_visible) {
        _stopLocation();
        return;
      }
      if (_positions == null && !_locationUnavailable) {
        unawaited(_startLocation());
      }
      _updateLocationStatus();
      unawaited(_refreshRoute());
      unawaited(_followPosition());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _stopLocation();
    } else if (mounted) {
      setState(() => _locationUnavailable = false);
      unawaited(_startLocation());
    }
  }

  void _stopLocation() {
    if (_positions == null && !_starting && _position == null && _route == null)
      return;
    _locationEpoch++;
    _routeEpoch++;
    final subscription = _positions;
    _positions = null;
    _starting = false;
    if (subscription != null) unawaited(subscription.cancel());
    setState(() {
      _position = null;
      _route = null;
      _hasFix = false;
      _waitingForAccuracy = false;
      _routeNeedsUpdate = false;
      _lastFollowPoint = null;
    });
    _schedulePaint();
  }

  void _updateLocationStatus() {
    final point = _current;
    final hasFix = point != null;
    final origin = _previousOrigin;
    final needsUpdate =
        _route != null &&
        (point == null ||
            (origin != null && routeDistance(point, origin) >= 80));
    if (hasFix == _hasFix && needsUpdate == _routeNeedsUpdate) return;
    setState(() {
      _hasFix = hasFix;
      _routeNeedsUpdate = needsUpdate;
    });
    _schedulePaint();
  }

  void _receivePosition(Position position) {
    final point = _usablePoint(position);
    if (point == null) {
      if (_current == null && !_waitingForAccuracy) {
        setState(() => _waitingForAccuracy = true);
      }
      return;
    }

    // Keep a fresh fix even while stationary, without repainting for GPS jitter.
    _position = position;
    if (_waitingForAccuracy) setState(() => _waitingForAccuracy = false);
    _updateLocationStatus();
    final previous = _drawnPosition;
    if (previous == null || routeDistance(previous, point) >= 6)
      _schedulePaint();
    unawaited(_followPosition());
    unawaited(_refreshRoute());
  }

  Future<void> _startLocation({bool request = false}) async {
    if (!FreeRiderMap.isSupported ||
        !_visible ||
        _positions != null ||
        _starting)
      return;
    _starting = true;
    final epoch = ++_locationEpoch;
    try {
      if (!kIsWeb &&
          !await Geolocator.isLocationServiceEnabled().timeout(
            const Duration(seconds: 4),
          )) {
        throw StateError('Location disabled');
      }
      if (!(kIsWeb && request)) {
        var permission = await Geolocator.checkPermission().timeout(
          const Duration(seconds: 4),
        );
        if (request && permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission().timeout(
            const Duration(seconds: 30),
          );
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          throw StateError('Location permission required');
        }
      }
      if (!_visible || epoch != _locationEpoch) return;
      if (_locationUnavailable) setState(() => _locationUnavailable = false);
      _positions =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 0,
            ),
          ).listen(
            (position) {
              if (_visible && epoch == _locationEpoch)
                _receivePosition(position);
            },
            onError: (Object error) {
              if (epoch != _locationEpoch || !mounted) return;
              _stopLocation();
              if (mounted) setState(() => _locationUnavailable = true);
            },
            onDone: () {
              if (epoch != _locationEpoch || !mounted) return;
              _stopLocation();
              if (mounted) setState(() => _locationUnavailable = true);
            },
          );
    } catch (_) {
      if (mounted && epoch == _locationEpoch)
        setState(() => _locationUnavailable = true);
    } finally {
      if (epoch == _locationEpoch) _starting = false;
    }
  }

  Future<void> _enableRouting() async {
    if (_routing.base == null || !_visible) return;
    final allowed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: OxroText(
          _routing.demo ? 'Test road routing' : 'Show road route',
        ),
        content: OxroText(
          'Your current location and this order’s destination will be sent to ${_routing.base!.host} to calculate and refresh driving directions. ${_routing.demo ? 'Public demo: non-commercial testing only. ' : ''}Location sharing stops when you leave this map or disable routing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const OxroText('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const OxroText('Show route'),
          ),
        ],
      ),
    );
    if (!mounted || allowed != true) return;
    setState(() {
      _routeEnabled = true;
      _locationUnavailable = false;
      _routeError = false;
    });
    _cameraMovedByUser = false;
    await _startLocation(request: true);
    if (mounted) unawaited(_refreshRoute());
  }

  void _disableRouting() {
    _routeEpoch++;
    setState(() {
      _routeEnabled = false;
      _route = null;
      _routeError = false;
      _routeNeedsUpdate = false;
    });
    _schedulePaint();
  }

  Future<void> _refreshRoute() async {
    final current = _current;
    if (!_visible ||
        !_routeEnabled ||
        _routingBusy ||
        current == null ||
        _routing.base == null)
      return;
    final now = DateTime.now();
    if (!shouldRefreshRoute(
      now: now,
      lastAttempt: _lastAttempt,
      current: current,
      previousOrigin: _previousOrigin,
      hasRoute: _route != null,
    ))
      return;
    _lastAttempt = now;
    final epoch = _routeEpoch;
    final fit = _route == null;
    setState(() {
      _routingBusy = true;
      _routeError = false;
    });
    try {
      final route = await _routing.route(current, widget.point);
      if (!_visible ||
          epoch != _routeEpoch ||
          !_routeEnabled ||
          _current == null)
        return;
      _previousOrigin = current;
      setState(() {
        _route = route;
        _routeNeedsUpdate = false;
      });
      _schedulePaint();
      if (fit && !_follow && !_cameraMovedByUser) unawaited(_fitRoute());
    } catch (_) {
      if (mounted && epoch == _routeEpoch) {
        setState(() => _routeError = true);
      }
    } finally {
      if (mounted) setState(() => _routingBusy = false);
    }
  }

  void _setMap(MapLibreMapController? map) {
    _mapEpoch++;
    setState(() {
      _controller = map;
      _rider = null;
      _line = null;
      _casing = null;
      _destinationDrawn = false;
      _drawnRoute = null;
      _drawnPosition = null;
      _lastFollowPoint = null;
    });
    if (map != null) {
      _schedulePaint();
      if (_route != null && !_follow) unawaited(_fitRoute());
      unawaited(_followPosition());
    }
  }

  void _stopFollowing() {
    if (_follow) setState(() => _follow = false);
  }

  void _onUserPan() {
    _cameraMovedByUser = true;
    _stopFollowing();
  }

  void _toggleFollowing() {
    if (_follow) {
      _stopFollowing();
      return;
    }
    setState(() {
      _follow = true;
      _locationUnavailable = false;
      _lastFollowPoint = null;
    });
    if (_current == null) unawaited(_startLocation(request: true));
    unawaited(_followPosition());
  }

  Future<void> _followPosition() async {
    final map = _controller;
    final point = _current;
    if (map == null || point == null || !_follow || !_visible || _cameraBusy)
      return;

    final previous = _lastFollowPoint;
    final now = DateTime.now();
    final lastUpdate = _lastFollowTime;
    if (previous != null &&
        (routeDistance(previous, point) < 12 ||
            (lastUpdate != null &&
                now.difference(lastUpdate) < const Duration(seconds: 2)))) {
      return;
    }

    _cameraBusy = true;
    _lastFollowPoint = point;
    _lastFollowTime = now;
    try {
      await map
          .animateCamera(
            previous == null
                ? CameraUpdate.newLatLngZoom(point, 16.5)
                : CameraUpdate.newLatLng(point),
            duration: const Duration(milliseconds: 450),
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // A reloaded map starts following again from its next location fix.
    } finally {
      _cameraBusy = false;
    }
  }

  void _schedulePaint() {
    _paintAgain = true;
    if (!_paintBusy) unawaited(_paint());
  }

  Future<void> _paint() async {
    if (_paintBusy) return;
    _paintBusy = true;
    try {
      while (_paintAgain && mounted) {
        _paintAgain = false;
        final controller = _controller;
        final epoch = _mapEpoch;
        if (controller == null) break;
        bool active() => mounted && epoch == _mapEpoch;
        final route = _route;
        final position = _current;
        try {
          if (!identical(route, _drawnRoute) ||
              (route == null && (_line != null || _casing != null))) {
            if (route == null) {
              if (_line != null) await controller.removeLine(_line!);
              if (!active()) continue;
              _line = null;
              if (_casing != null) await controller.removeLine(_casing!);
              if (!active()) continue;
              _casing = null;
            } else {
              final casing = LineOptions(
                geometry: route.points,
                lineColor: '#ffffff',
                lineWidth: 9.0,
              );
              final line = LineOptions(
                geometry: route.points,
                lineColor: '#002046',
                lineWidth: 5.5,
              );
              if (_casing == null) {
                final created = await controller.addLine(casing);
                if (!active()) continue;
                _casing = created;
              } else {
                await controller.updateLine(_casing!, casing);
              }
              if (!active()) continue;
              if (_line == null) {
                final created = await controller.addLine(line);
                if (!active()) continue;
                _line = created;
              } else {
                await controller.updateLine(_line!, line);
              }
            }
            if (!active()) continue;
            _drawnRoute = route;
          }
          if (!_destinationDrawn) {
            await controller.addCircle(
              CircleOptions(
                geometry: widget.point,
                circleRadius: 13,
                circleColor: widget.dropOff ? '#006e2a' : '#002046',
                circleStrokeColor: '#ffffff',
                circleStrokeWidth: 3,
              ),
            );
            if (!active()) continue;
            _destinationDrawn = true;
          }
          if (position == null) {
            if (_rider != null) await controller.removeCircle(_rider!);
            if (!active()) continue;
            _rider = null;
            _drawnPosition = null;
          } else if (_rider == null) {
            final created = await controller.addCircle(
              CircleOptions(
                geometry: position,
                circleColor: '#1976d2',
                circleRadius: 9,
                circleStrokeColor: '#ffffff',
                circleStrokeWidth: 3,
              ),
            );
            if (!active()) continue;
            _rider = created;
            _drawnPosition = position;
          } else {
            final from = _drawnPosition ?? position;
            final distance = routeDistance(from, position);
            if (distance < 6) continue;
            final frames = distance <= 100 ? 3 : 1;
            for (var i = 1; i <= frames && active(); i++) {
              // Skip old animation frames when a newer fix is queued.
              if (_paintAgain && _current != position) break;
              final t = i / frames;
              final intermediate = LatLng(
                from.latitude + (position.latitude - from.latitude) * t,
                from.longitude + (position.longitude - from.longitude) * t,
              );
              await controller.updateCircle(
                _rider!,
                CircleOptions(geometry: intermediate),
              );
              if (!active()) break;
              _drawnPosition = intermediate;
              if (i < frames)
                await Future<void>.delayed(const Duration(milliseconds: 70));
            }
          }
        } catch (_) {
          /* Map style may be disposed/reloaded; keep navigation available. */
        }
      }
    } finally {
      _paintBusy = false;
    }
  }

  Future<void> _fitRoute() async {
    final controller = _controller;
    if (controller == null || !_visible) return;
    final points = <LatLng>[
      widget.point,
      if (_current != null) _current!,
      ...?_route?.points,
    ];
    try {
      if (points.length == 1) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(widget.point, 16),
        );
        return;
      }
      final minLat = points.map((p) => p.latitude).reduce(math.min);
      final maxLat = points.map((p) => p.latitude).reduce(math.max);
      final minLng = points.map((p) => p.longitude).reduce(math.min);
      final maxLng = points.map((p) => p.longitude).reduce(math.max);
      if (maxLat - minLat < .0001 && maxLng - minLng < .0001) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(widget.point, 16),
        );
      } else {
        await controller.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: LatLng(minLat, minLng),
              northeast: LatLng(maxLat, maxLng),
            ),
            left: 36,
            right: 36,
            top: 122,
            bottom: 80,
          ),
        );
      }
    } catch (_) {
      /* External directions remain available. */
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationEpoch++;
    _routeEpoch++;
    _tick?.cancel();
    final subscription = _positions;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }

  String _status() {
    final route = _route;
    if (route != null) {
      final estimate = '${route.distanceLabel} · ${route.etaLabel} est.';
      if (!_hasFix) return '$estimate · waiting for GPS';
      if (_routeError) return '$estimate · last route';
      if (_routingBusy || _routeNeedsUpdate) return '$estimate · updating';
      return estimate;
    }
    if (_routingBusy) return 'Calculating road route…';
    if (_routeError) return 'Route unavailable · use directions';
    if (_waitingForAccuracy) return 'Waiting for precise GPS…';
    if (_locationUnavailable) {
      return _follow || _routeEnabled
          ? 'Allow location access to use GPS'
          : 'Use directions or turn on GPS';
    }
    if (_routeEnabled)
      return _hasFix ? 'Waiting to calculate route…' : 'Waiting for GPS…';
    return _hasFix
        ? 'Live location · use directions for route'
        : 'Use directions for the road route';
  }

  @override
  Widget build(BuildContext context) {
    final ready = _controller != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        FreeRiderMap(
          center: widget.point,
          zoom: 15.5,
          onStyleReady: _setMap,
          onRetry: () => _setMap(null),
          onUserPan: _onUserPan,
        ),
        if (FreeRiderMap.isSupported) ...[
          Positioned(
            top: 50,
            left: 10,
            right: 62,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OxroText(
                      widget.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    OxroText(_status(), style: const TextStyle(fontSize: 12)),
                    if (_routeEnabled)
                      OxroText(
                        _routing.demo
                            ? 'Demo routing · no live traffic'
                            : 'Driving estimate · no live traffic',
                        style: const TextStyle(fontSize: 10),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 50,
            right: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filledTonal(
                  tooltip: _follow ? 'Stop following rider' : 'Follow rider',
                  onPressed: ready ? _toggleFollowing : null,
                  icon: Icon(
                    _follow ? Icons.navigation_rounded : Icons.my_location,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Show route or destination',
                  onPressed: ready
                      ? () {
                          _stopFollowing();
                          unawaited(_fitRoute());
                        }
                      : null,
                  icon: const Icon(Icons.center_focus_strong),
                ),
              ],
            ),
          ),
          if (_routing.base != null && ready)
            Positioned(
              bottom: 28,
              left: 10,
              right: 72,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: _routeEnabled
                      ? _disableRouting
                      : () => unawaited(_enableRouting()),
                  icon: Icon(_routeEnabled ? Icons.close : Icons.alt_route),
                  label: OxroText(
                    _routeEnabled ? 'Stop route' : 'Show road route',
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
