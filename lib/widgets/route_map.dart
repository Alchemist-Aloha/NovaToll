import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nova_toll/core/geo_point.dart';
import 'package:nova_toll/theme/brand.dart';

/// The supplied 1429 x 1707 artwork with image-calibrated ramp markers.
///
/// RouteMap deliberately reports all records belonging to a selected visual
/// point. The parent remains responsible for selecting a direction or route.
class RouteMap extends StatefulWidget {
  const RouteMap({
    super.key,
    required this.ramps,
    required this.onChoose,
    this.entry,
    this.exit,
    this.reachableIds,
    this.overlayExtent,
    this.fitBottomPadding = 0,
    this.location,
    this.locating = false,
    this.onLocate,
  });

  final List<Map<String, dynamic>> ramps;
  final void Function(List<Map<String, dynamic>>) onChoose;

  /// Map records of the selected ends, pinned as A and B above all dots.
  final Map<String, dynamic>? entry;
  final Map<String, dynamic>? exit;
  final Set<String>? reachableIds;

  /// Fraction of the map height covered by an overlay such as the trip sheet.
  /// Only the floating map controls follow it; the artwork does not move.
  final ValueListenable<double>? overlayExtent;

  /// Bottom inset the artwork is fitted and clamped against.
  final double fitBottomPadding;

  /// Device position, or null while unknown. Listened to by the dot alone so
  /// that GPS updates do not rebuild the map.
  final ValueListenable<GeoPoint?>? location;
  final bool locating;

  /// Toggles the location dot. The button is hidden when null.
  final VoidCallback? onLocate;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _Point {
  _Point(this.key, this.name, this.road, this.x, this.y, this.records);
  final String key;
  final String name;
  final String road;
  final double x;
  final double y;
  final List<Map<String, dynamic>> records;
}

/// Paints each child centered on its map position at a constant screen size.
/// Zooming therefore only repaints; no marker is rebuilt or laid out.
class _MarkerDelegate extends FlowDelegate {
  _MarkerDelegate(this.transform, this.positions, {this.pairGap = 0})
    : super(repaint: transform);
  final TransformationController transform;
  final List<Offset> positions;

  /// Minimum screen distance between a pair, so neither pin hides the other.
  final double pairGap;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      constraints.loosen();

  @override
  void paintChildren(FlowPaintingContext context) {
    final scale = 1 / transform.value.getMaxScaleOnAxis();
    var positions = this.positions;
    if (pairGap > 0 && positions.length == 2) {
      final [a, b] = positions;
      final distance = (b - a).distance;
      final missing = pairGap * scale - distance;
      if (missing > 0) {
        final direction = distance == 0
            ? const Offset(1, 0)
            : (b - a) / distance;
        positions = [
          a - direction * (missing / 2),
          b + direction * (missing / 2),
        ];
      }
    }
    for (var i = 0; i < context.childCount; i++) {
      final size = context.getChildSize(i)!;
      context.paintChild(
        i,
        transform: Matrix4.diagonal3Values(scale, scale, 1)
          ..setTranslationRaw(
            positions[i].dx - size.width / 2 * scale,
            positions[i].dy - size.height / 2 * scale,
            0,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_MarkerDelegate oldDelegate) =>
      transform != oldDelegate.transform ||
      pairGap != oldDelegate.pairGap ||
      !listEquals(positions, oldDelegate.positions);
}

class _RouteMapState extends State<RouteMap> {
  static const _mapWidth = 1429.0;
  static const _mapHeight = 1707.0;
  final _controller = TransformationController();
  Size _viewport = Size.zero;
  bool _didFit = false;
  Size _fittedViewport = Size.zero;
  double _fittedBottomPadding = 0;
  bool _userInteracted = false;

  static const _mapInset = 12.0;
  static const _tapDiameter = 56.0;
  bool _normalizing = false;
  bool _fitPending = false;
  static const _minimumUsableHeight = 80.0;

  late List<_Point> _points;
  late List<(GeoPoint, Offset)> _controlPoints;

  double get _fitPadding => widget.fitBottomPadding;

  double get _usableHeight => math.max(
    _minimumUsableHeight,
    _viewport.height - _mapInset * 2 - _fitPadding,
  );

  /// Map height left visible above the overlay, for placing controls.
  double _visibleHeight(double overlay) =>
      _viewport.height * (1 - overlay) - _mapInset * 2;

  double get _minimumScale => math.min(
    (_viewport.width - _mapInset * 2) / _mapWidth,
    _usableHeight / _mapHeight,
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTransform);
    _indexRamps();
  }

  @override
  void didUpdateWidget(RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.ramps, widget.ramps)) _indexRamps();
    final exit = widget.exit;
    if (exit != null &&
        (oldWidget.exit == null ||
            _pointKey(oldWidget.exit!) != _pointKey(exit))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showPins());
    }
  }

  /// Returns to the full map when a newly chosen trip is outside the view.
  void _showPins() {
    if (!mounted || _viewport.isEmpty) return;
    final view =
        Offset.zero & Size(_viewport.width, _usableHeight + _mapInset * 2);
    final hidden = [widget.entry, widget.exit].nonNulls
        .map(_pinPosition)
        .nonNulls
        .any(
          (p) =>
              !view.contains(MatrixUtils.transformPoint(_controller.value, p)),
        );
    if (hidden) _fit();
  }

  void _indexRamps() {
    _points = _groupPoints();
    _controlPoints = [
      ..._landmarks,
      for (final ramp in widget.ramps)
        if ((
              double.tryParse('${ramp['latitude']}'),
              double.tryParse('${ramp['longitude']}'),
              _position(ramp),
            )
            case (final latitude?, final longitude?, [final x, final y]))
          ((latitude: latitude, longitude: longitude), Offset(x, y)),
    ];
  }

  @override
  void dispose() {
    _controller.removeListener(_onTransform);
    _controller.dispose();
    super.dispose();
  }

  Matrix4 get _fitMatrix {
    final scale = _minimumScale;
    // InteractiveViewer measures all three axes, including for a 2D map.
    final matrix = Matrix4.diagonal3Values(scale, scale, scale);
    matrix.setTranslationRaw(
      (_viewport.width - _mapWidth * scale) / 2,
      _mapInset + (_usableHeight - _mapHeight * scale) / 2,
      0,
    );
    return matrix;
  }

  void _onTransform() {
    if (_normalizing || _viewport.isEmpty) return;
    final matrix = _controller.value;
    final scale = matrix.getMaxScaleOnAxis();
    final minimum = _minimumScale;
    Matrix4 normalized;
    if (scale <= minimum + .000001) {
      normalized = _fitMatrix;
    } else {
      normalized = matrix.clone();
      final width = _mapWidth * scale;
      final height = _mapHeight * scale;
      final x = width <= _viewport.width - _mapInset * 2
          ? (_viewport.width - width) / 2
          : matrix.storage[12]
                .clamp(_viewport.width - _mapInset - width, _mapInset)
                .toDouble();
      final y = height <= _usableHeight
          ? _mapInset + (_usableHeight - height) / 2
          : matrix.storage[13]
                .clamp(_mapInset + _usableHeight - height, _mapInset)
                .toDouble();
      normalized.setTranslationRaw(x, y, 0);
    }
    if (normalized != matrix) {
      _normalizing = true;
      _controller.value = normalized;
      _normalizing = false;
    }
  }

  String _road(dynamic road) =>
      <String, String>{
        '495': 'I-495',
        '95': 'I-95',
        '395': 'I-395',
        '66': 'I-66',
        '66outside': 'I-66 outside Beltway',
      }['$road'] ??
      '$road';

  String _normalize(String value) => value
      .replaceFirst(RegExp(r'^I-\d+(?: (?:east|west))? · '), '')
      .replaceFirst(RegExp(r' \((?:express|regular lanes)\)$'), '')
      .replaceFirst(RegExp(r'\s+(?:NB|SB)$'), '')
      .replaceAll(
        '495 Express Lanes Start/Georg Wash. Mem. Pkwy.',
        'George Washington Memorial Parkway',
      )
      .replaceAll(
        '495 Express Lanes End/George Wash. Mem. Pkwy.',
        'George Washington Memorial Parkway',
      );

  List<double>? _position(Map<String, dynamic> record) {
    final mapX = record['mapX'];
    final mapY = record['mapY'];
    if (mapX is num &&
        mapY is num &&
        mapX.isFinite &&
        mapY.isFinite &&
        mapX >= 0 &&
        mapX <= _mapWidth &&
        mapY >= 0 &&
        mapY <= _mapHeight) {
      return [mapX.toDouble(), mapY.toDouble()];
    }
    final id = '${record['id'] ?? ''}';
    const west = <String, List<double>>{
      '50': [712, 311],
      'monument': [653, 328],
      'stringfellow': [608, 340],
      '28': [510, 376],
      '29g': [239, 500],
    };
    if (id.startsWith('66w:') || id.startsWith('66g:')) {
      return west[id.split(':').last];
    }
    final latitude = double.tryParse('${record['latitude'] ?? ''}');
    final longitude = double.tryParse('${record['longitude'] ?? ''}');
    if (latitude == null || longitude == null) {
      return null;
    }
    final road = '${record['road'] ?? record['group'] ?? ''}';
    if (road.startsWith('66')) {
      return _interpolate(longitude, const [
        [-77.235, 905, 257],
        [-77.217, 917, 251],
        [-77.199, 957, 215],
        [-77.182, 984, 206],
        [-77.166, 1026, 231],
        [-77.152, 1067, 251],
        [-77.124, 1116, 267],
        [-77.10, 1138, 243],
        [-77.084, 1180, 232],
        [-77.068, 1225, 208],
        [-77.055, 1255, 220],
      ]);
    }
    if (road == '495') {
      return _interpolate(latitude, const [
        [38.969, 994, 27],
        [38.964, 982, 54],
        [38.945, 947, 100],
        [38.931, 928, 147],
        [38.9275, 924, 170],
        [38.9193, 927, 194],
        [38.9105, 924, 221],
        [38.886, 916, 253],
        [38.8758, 917, 294],
        [38.854, 919, 362],
        [38.84, 927, 393],
        [38.82, 917, 443],
        [38.811, 940, 466],
        [38.80, 988, 493],
        [38.79, 1009, 508],
      ]);
    }
    if (road == '395' || (road == '95' && latitude > 38.801)) {
      return _interpolate(latitude, const [
        [38.883, 1297, 278],
        [38.8664, 1276, 294],
        [38.851, 1243, 345],
        [38.845, 1207, 374],
        [38.83, 1137, 414],
        [38.811, 1051, 468],
        [38.80, 1009, 508],
      ]);
    }
    return _interpolate(latitude, const [
      [38.80, 1009, 508],
      [38.77, 998, 552],
      [38.75, 995, 604],
      [38.729, 982, 656],
      [38.70, 933, 707],
      [38.681, 918, 760],
      [38.6704, 904, 801],
      [38.6565, 869, 823],
      [38.6362, 800, 853],
      [38.608, 778, 921],
      [38.574, 740, 1002],
      [38.52, 691, 1113],
      [38.483, 602, 1232],
      [38.4525, 573, 1303],
      [38.422, 533, 1388],
      [38.38, 533, 1450],
      [38.344, 488, 1507],
      [38.30, 422, 1580],
      [38.26, 399, 1640],
    ]);
  }

  List<double> _interpolate(double value, List<List<num>> anchors) {
    final points = [...anchors]..sort((a, b) => b.first.compareTo(a.first));
    if (value >= points.first.first) {
      return [points.first[1].toDouble(), points.first[2].toDouble()];
    }
    if (value <= points.last.first) {
      return [points.last[1].toDouble(), points.last[2].toDouble()];
    }
    for (var i = 1; i < points.length; i++) {
      if (value >= points[i].first) {
        final a = points[i - 1], b = points[i];
        final f = (a.first - value) / (a.first - b.first);
        return [
          a[1] + f * (b[1] - a[1]),
          a[2] + f * (b[2] - a[2]),
        ].map((e) => e.toDouble()).toList();
      }
    }
    return [0, 0];
  }

  /// Public OpenStreetMap coordinates for places without a located ramp.
  static const _landmarks = <(GeoPoint, Offset)>[
    ((latitude: 38.818, longitude: -77.6405), Offset(140, 443)), // Haymarket
    ((latitude: 38.8, longitude: -77.605), Offset(239, 500)), // Gainesville
    ((latitude: 38.8015, longitude: -77.518), Offset(415, 468)), // Sudley Rd
    ((latitude: 38.8442, longitude: -77.434), Offset(510, 376)), // Route 28
    ((latitude: 38.8534, longitude: -77.3942), Offset(568, 352)), // Route 286
    ((latitude: 38.861, longitude: -77.353), Offset(712, 311)), // Route 50
    ((latitude: 38.8687, longitude: -77.3099), Offset(805, 282)), // Route 123
    ((latitude: 38.878, longitude: -77.265), Offset(869, 266)), // Vaden Dr
    ((latitude: 38.7509, longitude: -77.4753), Offset(433, 603)), // Manassas
    ((latitude: 38.9695, longitude: -77.3859), Offset(622, 27)), // Herndon
    ((latitude: 38.8513, longitude: -77.0397), Offset(1308, 325)), // DCA
    ((latitude: 38.3001, longitude: -77.4571), Offset(458, 1626)), // F'burg
  ];

  /// Least-squares fit of the artwork to geographic coordinates.
  static Offset _affine(GeoPoint p) {
    final north = p.latitude - 38.7, east = p.longitude + 77.3;
    return Offset(
      785.5 - 63.6 * north + 1919.5 * east,
      709.9 - 2386 * north - 4.3 * east,
    );
  }

  /// Approximate artwork position of [location], or null outside the map.
  ///
  /// The artwork is not to scale, so the overall fit is corrected by the
  /// distance-weighted error at nearby known places.
  Offset? _project(GeoPoint location) {
    var correction = Offset.zero;
    var total = 0.0;
    for (final (place, position) in _controlPoints) {
      final north = place.latitude - location.latitude;
      final east = (place.longitude - location.longitude) * .78;
      final weight = 1 / (north * north + east * east + 1e-8);
      correction += (position - _affine(place)) * weight;
      total += weight;
    }
    final result = _affine(location) + correction / total;
    return (Offset.zero & const Size(_mapWidth, _mapHeight)).contains(result)
        ? result
        : null;
  }

  String _pointKey(Map<String, dynamic> ramp) =>
      ramp['mapKey'] as String? ??
      '${ramp['road'] ?? ramp['group'] ?? ''}:${_normalize('${ramp['mapLabel'] ?? ramp['label'] ?? ramp['name'] ?? ramp['id'] ?? ''}')}';

  /// The dot for [ramp] when there is one, so that pin and dot coincide.
  Offset? _pinPosition(Map<String, dynamic> ramp) {
    final key = _pointKey(ramp);
    for (final point in _points) {
      if (point.key == key) return Offset(point.x, point.y);
    }
    return switch (_position(ramp)) {
      [final x, final y] => Offset(x, y),
      _ => null,
    };
  }

  List<_Point> _groupPoints() {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final ramp in widget.ramps) {
      if (_position(ramp) == null) continue;
      groups.putIfAbsent(_pointKey(ramp), () => []).add(ramp);
    }
    return groups.entries.map((entry) {
      final first = entry.value.first;
      final pos = _position(first)!;
      return _Point(
        entry.key,
        _normalize(
          '${first['mapLabel'] ?? first['label'] ?? first['name'] ?? ''}',
        ),
        '${first['road'] ?? first['group'] ?? ''}',
        pos[0],
        pos[1],
        entry.value,
      );
    }).toList();
  }

  bool _reachable(_Point point) {
    final ids = widget.reachableIds;
    return ids == null ||
        ids.contains(point.key) ||
        point.records.any(
          (r) => r['ramp'] == 'exit' && ids.contains('${r['id']}'),
        );
  }

  void _fit() {
    if (_viewport.isEmpty) {
      return;
    }
    _controller.value = _fitMatrix;
    _fittedViewport = _viewport;
    _fittedBottomPadding = _fitPadding;
    _userInteracted = false;
    _didFit = true;
  }

  void _scheduleFit() {
    if (_fitPending) return;
    final geometryChanged =
        _fittedViewport != _viewport || _fittedBottomPadding != _fitPadding;
    if (_didFit && !geometryChanged) return;
    _fitPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fitPending = false;
      if (!mounted) return;
      if (!_userInteracted) {
        _fit();
      } else {
        _fittedViewport = _viewport;
        _fittedBottomPadding = _fitPadding;
        _onTransform();
      }
    });
  }

  void _zoom(double factor) {
    final old = _controller.value.getMaxScaleOnAxis();
    final minimum = _viewport.isEmpty ? .08 : _minimumScale;
    final next = (old * factor).clamp(minimum, 4.0).toDouble();
    if (next <= minimum + .000001) {
      _fit();
      return;
    }
    final visible = _visibleHeight(widget.overlayExtent?.value ?? 0)
        .clamp(_minimumUsableHeight, _usableHeight)
        .toDouble();
    final center = Offset(_viewport.width / 2, _mapInset + visible / 2);
    final scene = MatrixUtils.transformPoint(
      _controller.value.clone()..invert(),
      center,
    );
    final ratio = next / old;
    final matrix = _controller.value.clone()
      ..translateByDouble(scene.dx, scene.dy, 0, 1)
      ..scaleByDouble(ratio, ratio, ratio, 1)
      ..translateByDouble(-scene.dx, -scene.dy, 0, 1);
    _userInteracted = true;
    _controller.value = matrix;
  }

  void _choose(_Point point, {Offset? viewportPosition}) {
    if (!_reachable(point)) {
      return;
    }
    final tapped =
        viewportPosition ??
        MatrixUtils.transformPoint(_controller.value, Offset(point.x, point.y));
    final overlap = _points
        .where(_reachable)
        .where(
          (p) =>
              (MatrixUtils.transformPoint(_controller.value, Offset(p.x, p.y)) -
                      tapped)
                  .distance <=
              24,
        )
        .toList();
    if (overlap.length > 1) {
      unawaited(
        showModalBottomSheet<void>(
          context: context,
          builder: (context) {
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Choose the ramp at this point',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  for (final candidate in overlap)
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(
                        '${_road(candidate.road)} · ${candidate.name}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.pop(context);
                        widget.onChoose(candidate.records);
                      },
                    ),
                ],
              ),
            );
          },
        ),
      );
    } else {
      widget.onChoose(point.records);
    }
  }

  Future<void> _showSearch() async {
    final point = await showDialog<_Point>(
      context: context,
      builder: (context) => _RampSearchDialog(
        points: _points,
        roadLabel: _road,
        isReachable: _reachable,
      ),
    );
    if (mounted && point != null && _reachable(point)) {
      widget.onChoose(point.records);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final point in _points)
        if (_reachable(point)) point,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final window = MediaQuery.sizeOf(context);
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : window.width;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : window.height;
        return SizedBox(
          width: width,
          height: height,
          child: LayoutBuilder(
            builder: (context, box) {
              _viewport = Size(box.maxWidth, box.maxHeight);
              _scheduleFit();
              final showFullMap =
                  MediaQuery.sizeOf(context).shortestSide >= 600;
              return ClipRRect(
                borderRadius: BorderRadius.circular(Brand.mapRadius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Isolated so a moving sheet does not repaint the map.
                    RepaintBoundary(
                      child: InteractiveViewer(
                        transformationController: _controller,
                        minScale: _minimumScale,
                        maxScale: 4,
                        boundaryMargin: const EdgeInsets.all(double.infinity),
                        constrained: false,
                        onInteractionStart: (_) => _userInteracted = true,
                        child: SizedBox(
                          width: _mapWidth,
                          height: _mapHeight,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/images/map.png',
                                fit: BoxFit.fill,
                              ),
                              Flow.unwrapped(
                                clipBehavior: Clip.none,
                                delegate: _MarkerDelegate(_controller, [
                                  for (final point in points)
                                    Offset(point.x, point.y),
                                ]),
                                children: [
                                  for (final point in points) _marker(point),
                                ],
                              ),
                              if (widget.location case final location?)
                                _locationLayer(location),
                              _pinLayer(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _overlay(showFullMap),
                    if (widget.onLocate case final onLocate?)
                      Positioned(
                        left: 12,
                        top: 12,
                        child: _mapButton(
                          widget.locating
                              ? Icons.my_location
                              : Icons.location_searching,
                          onLocate,
                          widget.locating
                              ? 'Hide my location'
                              : 'Show my location',
                          selected: widget.locating,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// Zoom controls and caption, kept just above the overlay. The widgets are
  /// built once here; a moving overlay only changes their padding.
  Widget _overlay(bool showFullMap) {
    final search = _mapButton(Icons.search, _showSearch, 'Search ramps');
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        search,
        const SizedBox(height: 8),
        _mapButton(Icons.add, () => _zoom(1.5), 'Zoom in'),
        const SizedBox(height: 8),
        _mapButton(Icons.remove, () => _zoom(1 / 1.5), 'Zoom out'),
        if (showFullMap) ...[
          const SizedBox(height: 8),
          _mapButton(Icons.fit_screen, _fit, 'Full map'),
        ],
      ],
    );
    final caption = _caption();
    Widget place(double overlay) => Stack(
      children: [
        Positioned(
          right: 12,
          bottom: 16 + _viewport.height * overlay,
          child: _visibleHeight(overlay) >= 232 ? controls : search,
        ),
        // Below this height the caption would meet the location button.
        if (_visibleHeight(overlay) >= 120)
          Positioned(
            left: 12,
            right: 72,
            bottom: 12 + _viewport.height * overlay,
            child: caption,
          ),
      ],
    );
    final extent = widget.overlayExtent;
    return extent == null
        ? place(0)
        : ValueListenableBuilder(
            valueListenable: extent,
            builder: (_, overlay, _) => place(overlay),
          );
  }

  Widget _caption() => Align(
    alignment: Alignment.bottomLeft,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Brand.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Brand.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.location]),
          builder: (_, _) {
            final location = widget.location?.value;
            return Text(
              !widget.locating
                  ? 'Illustrative map · not to scale'
                  : location == null
                  ? 'Finding your location…'
                  : _project(location) == null
                  ? 'Your location is outside this map'
                  : 'Illustrative map · location approximate',
              style: const TextStyle(fontSize: 12, color: Brand.ink),
            );
          },
        ),
      ),
    ),
  );

  Widget _locationLayer(ValueListenable<GeoPoint?> location) => IgnorePointer(
    child: ValueListenableBuilder(
      valueListenable: location,
      builder: (_, value, _) {
        final position = value == null ? null : _project(value);
        return Flow.unwrapped(
          clipBehavior: Clip.none,
          delegate: _MarkerDelegate(_controller, [?position]),
          children: [
            if (position != null)
              Semantics(
                label: 'Your approximate location',
                child: Container(
                  key: const ValueKey('my-location'),
                  width: 36,
                  height: 36,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Brand.location.withValues(alpha: .25),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Brand.location,
                      border: Border.all(color: Brand.white, width: 2.5),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _pinLayer() {
    final pins = [
      if (widget.entry case final entry?)
        if (_pinPosition(entry) case final position?)
          (position, _pin(entry, 'A', 'selected entry', Brand.ink)),
      if (widget.exit case final exit?)
        if (_pinPosition(exit) case final position?)
          (position, _pin(exit, 'B', 'selected exit', Brand.coral)),
    ];
    // Taps go to the dots underneath, so neighbouring ramps stay reachable.
    return IgnorePointer(
      child: Flow.unwrapped(
        clipBehavior: Clip.none,
        delegate: _MarkerDelegate(_controller, [
          for (final (position, _) in pins) position,
        ], pairGap: 34),
        children: [for (final (_, pin) in pins) pin],
      ),
    );
  }

  Widget _pin(
    Map<String, dynamic> ramp,
    String letter,
    String role,
    Color color,
  ) => Semantics(
    label:
        '${_normalize('${ramp['mapLabel'] ?? ramp['label'] ?? ''}')}, ${_road(ramp['road'])}, $role',
    excludeSemantics: true,
    // Fixed brand colors: the artwork is light in both themes.
    child: Container(
      key: ValueKey('ramp-pin:$letter'),
      width: 56,
      height: 56,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: .28),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Brand.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: Brand.ink.withValues(alpha: .35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: Brand.white,
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w700,
              fontSize: 18,
              height: 1,
            ),
          ),
        ),
      ),
    ),
  );

  // Local Elevation Rule: map controls are one of two places with shadows.
  Widget _mapButton(
    IconData icon,
    VoidCallback onPressed,
    String tooltip, {
    bool selected = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Brand.ink.withValues(alpha: .18),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Tooltip(
          message: tooltip,
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon),
            style: IconButton.styleFrom(
              backgroundColor: colors.surfaceContainerLowest,
              foregroundColor: selected ? colors.tertiary : colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
      ),
    );
  }

  Widget _marker(_Point point) => Semantics(
    button: true,
    label: '${point.name}, ${_road(point.road)}',
    onTap: () => _choose(point),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final box = context.findRenderObject()! as RenderBox;
        _choose(
          point,
          viewportPosition: box.globalToLocal(details.globalPosition),
        );
      },
      child: SizedBox.square(
        key: ValueKey('ramp-hit:${point.key}'),
        dimension: _tapDiameter,
        child: Center(
          child: Container(
            key: ValueKey('ramp-marker:${point.key}'),
            width: 20,
            height: 20,
            // Fixed brand colors: the artwork is light in both themes.
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Brand.white,
              border: Border.all(color: Brand.ink, width: 2.5),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RampSearchDialog extends StatefulWidget {
  const _RampSearchDialog({
    required this.points,
    required this.roadLabel,
    required this.isReachable,
  });
  final List<_Point> points;
  final String Function(dynamic) roadLabel;
  final bool Function(_Point) isReachable;

  @override
  State<_RampSearchDialog> createState() => _RampSearchDialogState();
}

class _RampSearchDialogState extends State<_RampSearchDialog> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final matches = widget.points
        .where(
          (point) => '${widget.roadLabel(point.road)} ${point.name}'
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList();
    return Dialog(
      child: SizedBox(
        width: 560,
        height: math.min(560, MediaQuery.sizeOf(context).height * .75),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Find a ramp',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close search',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => query = value),
                decoration: const InputDecoration(
                  labelText: 'Ramp or road',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: matches.isEmpty
                    ? const Center(child: Text('No matching ramps'))
                    : ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (context, index) {
                          final point = matches[index];
                          final reachable = widget.isReachable(point);
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            title: Text(
                              '${widget.roadLabel(point.road)} · ${point.name}',
                            ),
                            enabled: reachable,
                            subtitle: reachable
                                ? null
                                : const Text('Unavailable for this route'),
                            onTap: reachable
                                ? () => Navigator.pop(context, point)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
