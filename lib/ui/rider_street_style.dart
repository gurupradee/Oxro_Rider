import 'dart:convert';

const _tiles = 'streets';
const _openFreeMap = 'https://tiles.openfreemap.org';
const _name = [
  'coalesce',
  ['get', 'name:latin'],
  ['get', 'name_en'],
  ['get', 'name'],
  '',
];

/// Cartography for OpenStreetMap vector tiles. Labels and geometry come from
/// the tile source. Order pins and route overlays are drawn by RoutePreview.
final riderStreetStyle = jsonEncode({
  'version': 8,
  'name': 'Street map',
  'glyphs': '$_openFreeMap/fonts/{fontstack}/{range}.pbf',
  'sources': {
    _tiles: {
      'type': 'vector',
      'url': '$_openFreeMap/planet/latest',
      'attribution':
          '<a href="https://openstreetmap.org/copyright">© OpenStreetMap contributors</a> '
          '<a href="https://openmaptiles.org/">© OpenMapTiles</a>',
    },
  },
  'layers': [
    {
      'id': 'land',
      'type': 'background',
      'paint': {'background-color': '#f4f0e7'},
    },
    _surface('land-use', 'landuse', [
      'match',
      ['get', 'class'],
      ['residential', 'neighbourhood', 'suburb'],
      '#eee2d4',
      ['industrial', 'commercial', 'retail'],
      '#e8dfee',
      ['school', 'university', 'hospital'],
      '#f4e2d6',
      ['agriculture', 'farmland'],
      '#e8edce',
      '#f4f0e7',
    ], minZoom: 8),
    _surface(
      'vegetation',
      'landcover',
      [
        'match',
        ['get', 'class'],
        'wood',
        '#afcf9e',
        'grass',
        '#cfe5b7',
        'farmland',
        '#e6edc8',
        '#f4f0e7',
      ],
      filter: _classes(['wood', 'grass', 'farmland']),
      minZoom: 7,
    ),
    _surface('parks', 'park', '#c0dfa7', minZoom: 8),
    _surface('lakes-and-reservoirs', 'water', '#91c9e7', minZoom: 0),
    _line('rivers-and-streams', 'waterway', '#83bfdc', [
      'interpolate',
      ['linear'],
      ['zoom'],
      8,
      0.5,
      13,
      1.5,
      18,
      3,
    ], minZoom: 8),
    _surface(
      'buildings',
      'building',
      '#dfcfc3',
      minZoom: 14,
      outline: '#cfb9aa',
    ),
    _line(
      'railways',
      'transportation',
      '#9c9292',
      [
        'interpolate',
        ['linear'],
        ['zoom'],
        11,
        0.4,
        17,
        1.6,
      ],
      filter: _classes(['rail']),
      minZoom: 11,
      dash: [3, 2],
    ),
    ..._roads(
      'minor-roads',
      ['minor', 'service', 'unclassified', 'residential'],
      fill: '#ffffff',
      casing: '#bdac9d',
      minZoom: 12,
      widthAtZoom15: 2.9,
    ),
    ..._roads(
      'secondary-roads',
      ['secondary', 'tertiary'],
      fill: '#ffe4a5',
      casing: '#c99548',
      minZoom: 9,
      widthAtZoom15: 4.8,
    ),
    ..._roads(
      'primary-roads',
      ['primary'],
      fill: '#ffcf80',
      casing: '#bf8648',
      minZoom: 7,
      widthAtZoom15: 6.1,
    ),
    ..._roads(
      'highways',
      ['motorway', 'trunk'],
      fill: '#f7a67e',
      casing: '#b76b4d',
      minZoom: 5,
      widthAtZoom15: 7.2,
    ),
    _label(
      'road-names',
      'transportation_name',
      [
        'coalesce',
        ['get', 'name:latin'],
        ['get', 'name_en'],
        ['get', 'name'],
        ['get', 'ref'],
        '',
      ],
      minZoom: 12.5,
      size: 11,
      alongLine: true,
    ),
    _label(
      'water-names',
      'water_name',
      _name,
      minZoom: 11,
      size: 11,
      color: '#286281',
    ),
    _label(
      'local-landmarks',
      'poi',
      _name,
      minZoom: 15,
      size: 11,
      color: '#39665c',
      filter: _classes([
        'hospital',
        'school',
        'park',
        'place_of_worship',
        'bus',
        'railway',
        'town_hall',
        'attraction',
      ]),
    ),
    _label(
      'cities-and-towns',
      'place',
      _name,
      minZoom: 5,
      size: 14,
      bold: true,
      filter: _classes(['city', 'town', 'village']),
    ),
    _label(
      'neighbourhoods',
      'place',
      _name,
      minZoom: 12,
      size: 12,
      filter: _classes(['suburb', 'neighbourhood', 'quarter', 'hamlet']),
    ),
  ],
});

List<Object> _classes(List<String> values) => [
  'match',
  ['get', 'class'],
  values,
  true,
  false,
];

Map<String, Object> _surface(
  String id,
  String layer,
  Object color, {
  required double minZoom,
  List<Object>? filter,
  String? outline,
}) => {
  'id': id,
  'type': 'fill',
  'source': _tiles,
  'source-layer': layer,
  'minzoom': minZoom,
  if (filter != null) 'filter': filter,
  'paint': {
    'fill-color': color,
    if (outline != null) 'fill-outline-color': outline,
  },
};

Map<String, Object> _line(
  String id,
  String layer,
  String color,
  List<Object> width, {
  required double minZoom,
  List<Object>? filter,
  List<num>? dash,
}) => {
  'id': id,
  'type': 'line',
  'source': _tiles,
  'source-layer': layer,
  'minzoom': minZoom,
  if (filter != null) 'filter': filter,
  'layout': {'line-cap': 'round', 'line-join': 'round'},
  'paint': {
    'line-color': color,
    'line-width': width,
    if (dash != null) 'line-dasharray': dash,
  },
};

List<Map<String, Object>> _roads(
  String id,
  List<String> classes, {
  required String fill,
  required String casing,
  required double minZoom,
  required double widthAtZoom15,
}) {
  final filter = [
    'all',
    [
      'match',
      ['geometry-type'],
      ['LineString', 'MultiLineString'],
      true,
      false,
    ],
    _classes(classes),
  ];
  List<Object> width(double increase) => [
    'interpolate',
    ['exponential', 1.25],
    ['zoom'],
    5,
    0.45 + increase,
    11,
    1.15 + increase,
    15,
    widthAtZoom15 + increase,
    18,
    widthAtZoom15 * 2.3 + increase,
  ];

  return [
    _line(
      '$id-outline',
      'transportation',
      casing,
      width(1.25),
      minZoom: minZoom,
      filter: filter,
    ),
    _line(
      id,
      'transportation',
      fill,
      width(0),
      minZoom: minZoom,
      filter: filter,
    ),
  ];
}

Map<String, Object> _label(
  String id,
  String layer,
  List<Object> field, {
  required double minZoom,
  required double size,
  List<Object>? filter,
  bool alongLine = false,
  bool bold = false,
  String color = '#353d48',
}) => {
  'id': id,
  'type': 'symbol',
  'source': _tiles,
  'source-layer': layer,
  'minzoom': minZoom,
  if (filter != null) 'filter': filter,
  'layout': {
    'text-field': field,
    'text-font': [bold ? 'Noto Sans Bold' : 'Noto Sans Regular'],
    'text-size': size,
    if (alongLine) ...{'symbol-placement': 'line', 'symbol-spacing': 260},
  },
  'paint': {
    'text-color': color,
    'text-halo-color': '#ffffff',
    'text-halo-width': 1.25,
  },
};
