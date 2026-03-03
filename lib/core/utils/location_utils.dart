import 'dart:math';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../constants/map_constants.dart';

abstract final class LocationUtils {
  static final _random = Random();

  /// Fuzzes a location by a random distance between [minFuzzMeters] and
  /// [maxFuzzMeters] in a random direction to protect privacy.
  static LatLng fuzzLocation(LatLng location) {
    final distance = MapConstants.minFuzzMeters +
        _random.nextInt(
            MapConstants.maxFuzzMeters - MapConstants.minFuzzMeters + 1);
    final bearing = _random.nextDouble() * 2 * pi;

    // Earth radius in meters
    const earthRadius = 6371000.0;

    final lat1 = location.latitude * pi / 180;
    final lng1 = location.longitude * pi / 180;
    final angularDistance = distance / earthRadius;

    final lat2 = asin(
      sin(lat1) * cos(angularDistance) +
          cos(lat1) * sin(angularDistance) * cos(bearing),
    );
    final lng2 = lng1 +
        atan2(
          sin(bearing) * sin(angularDistance) * cos(lat1),
          cos(angularDistance) - sin(lat1) * sin(lat2),
        );

    return LatLng(lat2 * 180 / pi, lng2 * 180 / pi);
  }

  /// Checks if a location is within NYC bounds.
  static bool isInNYC(LatLng location) {
    return location.latitude >= MapConstants.nycSouthWest.latitude &&
        location.latitude <= MapConstants.nycNorthEast.latitude &&
        location.longitude >= MapConstants.nycSouthWest.longitude &&
        location.longitude <= MapConstants.nycNorthEast.longitude;
  }
}
