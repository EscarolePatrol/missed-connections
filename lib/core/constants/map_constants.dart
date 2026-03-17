import 'package:google_maps_flutter/google_maps_flutter.dart';

abstract final class MapConstants {
  // Default center (used before GPS lock)
  static const defaultCenter = LatLng(40.7128, -74.0060);
  static const defaultZoom = 14.0;
  static const minZoom = 3.0;
  static const maxZoom = 18.0;

  // Query limits
  static const maxMarkersPerQuery = 50;
  static const geoQueryRadiusKm = 5.0;

  // Location fuzzing
  static const minFuzzMeters = 30;
  static const maxFuzzMeters = 80;
}
