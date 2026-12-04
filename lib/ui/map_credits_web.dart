import 'package:web/web.dart' as web;

/// All MapLibre views in OXRO Rider use FreeRiderMap, which supplies its own
/// visible attribution notice and a persistent licence button.
void useFlutterMapCredits() {
  const styleId = 'oxro-map-credits';
  if (web.document.getElementById(styleId) != null) return;

  final style = web.document.createElement('style')
    ..id = styleId
    ..textContent = '''
.maplibregl-map .maplibregl-ctrl-attrib,
.maplibregl-map .maplibregl-ctrl-logo {
  display: none !important;
}
''';
  web.document.head?.appendChild(style);
}
