import 'dart:async';

import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../data/partner_controller.dart';
import '../ui/components.dart';
import '../ui/free_rider_map.dart';
import '../ui/theme.dart';

// Illustrative service area only, not an official municipal or dispatch boundary.
// Replace with an assigned zone polygon from the backend before production.
final _zoneCenter = LatLng(11.235, 78.168);
final _zoneBoundary = <LatLng>[
  LatLng(11.210, 78.160),
  LatLng(11.214, 78.151),
  LatLng(11.237, 78.149),
  LatLng(11.260, 78.157),
  LatLng(11.267, 78.174),
  LatLng(11.255, 78.185),
  LatLng(11.231, 78.187),
  LatLng(11.211, 78.177),
  LatLng(11.210, 78.160),
];
const _zoneColor = '#ff781f';
const _zoneOutline = '#d65b12';
const _zoneZoom = 12.2;

class DemandZonesScreen extends StatefulWidget {
  const DemandZonesScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  State<DemandZonesScreen> createState() => _DemandZonesScreenState();
}

class _DemandZonesScreenState extends State<DemandZonesScreen> {
  MapLibreMapController? _map;
  bool _boundaryVisible = false;

  bool get _hasDemoZone =>
      widget.controller.snapshot?.riderSetup.deliveryZones.any(
        (zone) => zone.id == 'Namakkal/Namakkal',
      ) ??
      false;

  void _resetMap() {
    setState(() {
      _map = null;
      _boundaryVisible = false;
    });
  }

  Future<void> _drawZone(MapLibreMapController map) async {
    setState(() {
      _map = map;
      _boundaryVisible = false;
    });
    try {
      await map.addFill(
        FillOptions(
          geometry: [_zoneBoundary],
          fillColor: _zoneColor,
          fillOpacity: .22,
          fillOutlineColor: _zoneOutline,
        ),
      );
      if (!mounted || _map != map) return;
      await map.addLine(
        LineOptions(
          geometry: _zoneBoundary,
          lineColor: _zoneOutline,
          lineWidth: 3.0,
          lineOpacity: .95,
        ),
      );
      if (mounted && _map == map) setState(() => _boundaryVisible = true);
    } catch (_) {
      // Keep the basemap usable if the boundary layer could not be drawn.
    }
  }

  Future<void> _centerZone() async {
    try {
      await _map?.animateCamera(
        CameraUpdate.newLatLngZoom(_zoneCenter, _zoneZoom),
      );
    } catch (_) {
      if (mounted) notice(context, 'Map could not move. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const OxroText('Delivery Zone')),
      body: SafeArea(
        top: false,
        child: PageList(
          children: [
            if (!_hasDemoZone)
              EmptyPanel(
                Icons.map_outlined,
                'Delivery zone unavailable',
                'Select Namakkal town to see its illustrative boundary.',
              )
            else ...[
              const NavyPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Muted('YOUR DELIVERY ZONE', color: Oxro.paleBlue),
                    gap8,
                    Heading('Namakkal', color: Colors.white, size: 27),
                    gap4,
                    Muted('Sample service area', color: Oxro.paleBlue),
                  ],
                ),
              ),
              gap12,
              const Heading('Zone overview', size: 18),
              gap8,
              SizedBox(
                height: 400,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FreeRiderMap(
                        center: _zoneCenter,
                        zoom: _zoneZoom,
                        openAreaOnFailure: true,
                        onStyleReady: (map) => unawaited(_drawZone(map)),
                        onRetry: _resetMap,
                      ),
                      if (_boundaryVisible)
                        const Positioned(
                          top: 50,
                          left: 12,
                          child: Tag('Namakkal · Demo zone'),
                        ),
                      if (_map != null)
                        Positioned(
                          bottom: 32,
                          right: 12,
                          child: IconButton.filledTonal(
                            tooltip: 'Center zone',
                            onPressed: _centerZone,
                            icon: const Icon(Icons.center_focus_strong),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              gap12,
              Panel(
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xffff781f).withValues(alpha: .22),
                        border: Border.all(
                          color: const Color(0xffd65b12),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.map_outlined,
                        color: Color(0xffd65b12),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Heading('Namakkal delivery area', size: 16),
                          gap4,
                          Muted('Orange boundary indicates the sample zone.'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              gap12,
              const Muted(
                'Illustrative boundary only. Live coverage and demand will be configured by OXRO dispatch. This preview does not restrict or assign orders.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
