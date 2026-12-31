import 'dart:async';

import 'package:geolocator/geolocator.dart';

class FakeGeolocator extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.whileInUse;
  int listeners = 0;
  int starts = 0;
  // ignore: close_sinks, lives as long as the test.
  late final positions = StreamController<Position>.broadcast(
    onListen: () {
      starts++;
      listeners++;
    },
    onCancel: () => listeners--,
  );

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async => permission;
  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      positions.stream;
}

final testPosition = Position(
  latitude: 38.9,
  longitude: -77.2,
  timestamp: DateTime(2026),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);
