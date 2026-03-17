import 'dart:convert';
import 'package:http/http.dart' as http;

import '../constants/api_keys.dart';

class PlaceResult {
  final String placeId;
  final String description;
  const PlaceResult({required this.placeId, required this.description});
}

class PlaceDetails {
  final double latitude;
  final double longitude;
  final String name;
  const PlaceDetails({
    required this.latitude,
    required this.longitude,
    required this.name,
  });
}

class PlacesService {
  static const _base = 'https://maps.googleapis.com/maps/api';

  static Future<List<PlaceResult>> autocomplete(String input) async {
    if (input.trim().isEmpty) return [];
    try {
      final uri = Uri.parse(
        '$_base/place/autocomplete/json'
        '?input=${Uri.encodeComponent(input)}'
        '&key=${ApiKeys.googleMaps}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final predictions = data['predictions'] as List? ?? [];
      return predictions
          .map((p) => PlaceResult(
                placeId: p['place_id'] as String,
                description: p['description'] as String,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<PlaceDetails?> getDetails(String placeId) async {
    try {
      final uri = Uri.parse(
        '$_base/place/details/json'
        '?place_id=$placeId'
        '&fields=geometry,name,formatted_address'
        '&key=${ApiKeys.googleMaps}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final result = data['result'] as Map<String, dynamic>?;
      if (result == null) return null;
      final loc = (result['geometry'] as Map)['location'] as Map;
      final name =
          (result['name'] ?? result['formatted_address'] ?? '') as String;
      return PlaceDetails(
        latitude: (loc['lat'] as num).toDouble(),
        longitude: (loc['lng'] as num).toDouble(),
        name: name,
      );
    } catch (_) {
      return null;
    }
  }
}
