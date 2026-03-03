import 'package:google_maps_flutter/google_maps_flutter.dart';

abstract final class MapConstants {
  // NYC center
  static const nycCenter = LatLng(40.7128, -74.0060);
  static const defaultZoom = 12.0;
  static const minZoom = 10.0;
  static const maxZoom = 18.0;

  // NYC bounding box
  static const nycSouthWest = LatLng(40.4774, -74.2591);
  static const nycNorthEast = LatLng(40.9176, -73.7004);
  static final nycBounds = LatLngBounds(
    southwest: nycSouthWest,
    northeast: nycNorthEast,
  );

  // Query limits
  static const maxMarkersPerQuery = 50;
  static const geoQueryRadiusKm = 5.0;

  // Location fuzzing
  static const minFuzzMeters = 30;
  static const maxFuzzMeters = 80;
}
