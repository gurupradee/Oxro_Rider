import 'dart:async';
import 'package:flutter/material.dart';
import '../data/demo_weather.dart';
import 'components.dart';
import 'oxro_localization.dart';
import 'theme.dart';

class DemoWeatherCard extends StatefulWidget {
  const DemoWeatherCard({super.key, this.active = true});
  final bool active;
  @override
  State<DemoWeatherCard> createState() => _DemoWeatherCardState();
}
class _DemoWeatherCardState extends State<DemoWeatherCard> with WidgetsBindingObserver {
  final _weather = DemoWeather.instance;
  Timer? _timer;
  bool get _visible => mounted && widget.active &&
    (ModalRoute.of(context)?.isCurrent ?? false) &&
    WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }
  void _tick() {
    if (!_visible) return;
    if (_weather.enabled && _weather.status != DemoWeatherStatus.permission) {
      unawaited(_weather.refresh());
    }
    setState(() {});
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }
  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _weather, builder: (context, _) {
    final reading = _weather.reading;
    final loading = _weather.status == DemoWeatherStatus.loading;
    final title = !_weather.enabled ? 'Live weather incentive' : loading ? 'Checking local weather' :
      reading == null ? switch (_weather.status) {
        DemoWeatherStatus.permission => 'Location permission required',
        DemoWeatherStatus.gps => 'Turn on location and retry',
        _ => 'Weather unavailable',
      } : reading.severe ? 'Severe weather — ride safely' : reading.eligible ? 'Rain incentive active' : 'No rain incentive now';
    return NavyPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(14)),
          child: Icon(reading?.raining == true ? Icons.water_drop_outlined : Icons.cloud_outlined, color: Colors.white, size: 27)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Muted('LIVE WEATHER · DEMO', color: Oxro.paleBlue), gap4,
          Heading(title, size: 16, color: Colors.white),
        ])),
        if (reading != null) Mono('${reading.temperature.round()}°C', color: Colors.white, size: 20),
      ]), gap12,
      if (!_weather.enabled)
        const Muted('Use your approximate GPS location with Open-Meteo for weather checks while viewing this page.', color: Oxro.paleBlue)
      else if (loading)
        const LinearProgressIndicator(minHeight: 3)
      else if (reading != null) ...[
        Row(children: [
          Mono(reading.eligible ? '+₹15' : '₹0', size: 27, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(child: Muted(reading.eligible ? 'Demo extra per eligible order' : 'Rain bonus not active', color: Oxro.paleBlue)),
        ]), gap8,
        Muted('${(reading.rain + reading.showers).toStringAsFixed(1)} mm · ${TimeOfDay.fromDateTime(reading.fetchedAt.toLocal()).format(context)}', color: Oxro.paleBlue),
        if (reading.severe) ...[gap4, const Muted('Avoid unsafe riding conditions.', color: Colors.white)],
      ] else const Muted('Check GPS, location permission and internet access.', color: Oxro.paleBlue),
      gap8,
      const Muted('Weather by Open-Meteo · Model estimate · No wallet credit', color: Oxro.paleBlue, size: 11),
      gap8,
      Row(children: [
        Expanded(child: FilledButton.tonalIcon(
          onPressed: loading ? null : () => _weather.enabled ? _weather.refresh(interactive: true) : _weather.enable(),
          icon: Icon(_weather.enabled ? Icons.refresh : Icons.my_location, size: 18),
          label: OxroText(_weather.enabled ? 'Refresh weather' : 'Enable live weather'),
        )),
        if (_weather.enabled) ...[const SizedBox(width: 6), IconButton(
          tooltip: oxroTr(context, 'Disable live weather'), onPressed: _weather.disable,
          icon: const Icon(Icons.location_off_outlined, color: Colors.white))],
      ]),
    ]));
  });
}
