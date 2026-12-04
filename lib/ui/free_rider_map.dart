import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'map_credits_platform.dart'
    if (dart.library.js_interop) 'map_credits_web.dart';
import 'oxro_localization.dart';
import 'rider_street_style.dart';
import 'theme.dart';

/// One basemap configuration for district selection, zones and active orders.
class FreeRiderMap extends StatefulWidget {
  const FreeRiderMap({
    super.key,
    required this.center,
    required this.zoom,
    this.captureGestures = true,
    this.onStyleReady,
    this.onRetry,
    this.onUserPan,
    this.openAreaOnFailure = false,
  });

  final LatLng center;
  final double zoom;
  final bool captureGestures;
  final ValueChanged<MapLibreMapController>? onStyleReady;
  final VoidCallback? onRetry;
  final VoidCallback? onUserPan;
  final bool openAreaOnFailure;

  static bool get isSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  State<FreeRiderMap> createState() => _FreeRiderMapState();
}

class _FreeRiderMapState extends State<FreeRiderMap> {
  static const _fallbackStyle = 'https://tiles.openfreemap.org/styles/liberty';
  static final _mapGestures = <Factory<OneSequenceGestureRecognizer>>{
    const Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
  };

  MapLibreMapController? _map;
  Timer? _loadingTimer;
  Timer? _creditsTimer;
  int _attempt = 0;
  bool _ready = false;
  bool _showCredit = false;
  bool _timedOut = false;
  Widget? _mapView;

  @override
  void initState() {
    super.initState();
    if (FreeRiderMap.isSupported) {
      useFlutterMapCredits();
      _watchLoad();
    }
  }

  void _watchLoad() {
    _loadingTimer?.cancel();
    _loadingTimer = Timer(const Duration(seconds: 10), () {
      if (mounted && !_ready) setState(() => _timedOut = true);
    });
  }

  void _reset() {
    _creditsTimer?.cancel();
    widget.onRetry?.call();
    setState(() {
      _attempt++;
      _map = null;
      _mapView = null;
      _ready = false;
      _showCredit = false;
      _timedOut = false;
    });
    if (FreeRiderMap.isSupported) _watchLoad();
  }

  Widget _createMap() {
    final attempt = _attempt;
    return MapLibreMap(
      key: ValueKey(attempt),
      initialCameraPosition: CameraPosition(
        target: widget.center,
        zoom: widget.zoom,
      ),
      styleString: attempt.isEven ? riderStreetStyle : _fallbackStyle,
      myLocationEnabled: false,
      compassEnabled: false,
      attributionButtonPosition: AttributionButtonPosition.topRight,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      gestureRecognizers: widget.captureGestures ? _mapGestures : null,
      onMapCreated: (map) {
        if (mounted && attempt == _attempt) _map = map;
      },
      onStyleLoadedCallback: () {
        final map = _map;
        if (!mounted || attempt != _attempt || map == null) return;
        _loadingTimer?.cancel();
        if (!_ready || _timedOut) {
          setState(() {
            _ready = true;
            _showCredit = true;
            _timedOut = false;
          });
          _creditsTimer?.cancel();
          _creditsTimer = Timer(const Duration(seconds: 5), () {
            if (mounted && attempt == _attempt) {
              setState(() => _showCredit = false);
            }
          });
        }
        widget.onStyleReady?.call(map);
      },
    );
  }

  Future<void> _openArea() async {
    final point = widget.center;
    final zoom = widget.zoom.round();
    final uri = Uri.https(
      'www.openstreetmap.org',
    ).replace(fragment: 'map=$zoom/${point.latitude}/${point.longitude}');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Keep Retry available when the browser or OS refuses to open a link.
    }
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: OxroText('Could not open the map.')),
    );
  }

  Future<void> _openCredits() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const OxroText('Map data credits'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            onPressed: () => launchUrl(
              Uri.https('www.openstreetmap.org', '/copyright'),
              mode: LaunchMode.externalApplication,
            ),
            child: const OxroText('© OpenStreetMap contributors'),
          ),
          TextButton(
            onPressed: () => launchUrl(
              Uri.https('openmaptiles.org', '/docs/terminology/attribution/'),
              mode: LaunchMode.externalApplication,
            ),
            child: const OxroText('© OpenMapTiles'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const OxroText('Close'),
        ),
      ],
    ),
  );

  @override
  void dispose() {
    _creditsTimer?.cancel();
    _loadingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supported = FreeRiderMap.isSupported;
    return ColoredBox(
      color: context.colors.surfaceContainerLow,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (supported)
            Listener(
              onPointerMove: (event) {
                if (event.delta.distanceSquared > 4) widget.onUserPan?.call();
              },
              onPointerSignal: (event) {
                if (event is PointerScrollEvent) widget.onUserPan?.call();
              },
              child: _mapView ??= _createMap(),
            ),
          if (_showCredit)
            Positioned(
              top: 5,
              left: 8,
              right: 52,
              child: Align(
                alignment: Alignment.topLeft,
                child: Material(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    onTap: _openCredits,
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: OxroText(
                        '© OpenStreetMap contributors · © OpenMapTiles',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (kIsWeb && _ready)
            Positioned(
              top: 4,
              right: 6,
              child: IconButton.filledTonal(
                tooltip: 'Map data credits',
                icon: const Icon(Icons.info_outline, size: 19),
                onPressed: _openCredits,
              ),
            ),
          if (!_ready)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Material(
                  color: context.colors.surface,
                  elevation: 2,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (supported && !_timedOut)
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 10),
                              OxroText('Loading map…'),
                            ],
                          )
                        else ...[
                          OxroText(
                            supported
                                ? 'Map could not load'
                                : 'Map unavailable on this device',
                            textAlign: TextAlign.center,
                          ),
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              if (supported)
                                TextButton(
                                  onPressed: _reset,
                                  child: const OxroText('Retry map'),
                                ),
                              if (widget.openAreaOnFailure)
                                TextButton(
                                  onPressed: _openArea,
                                  child: const OxroText('Open in browser'),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
