import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class SanctuaryLocation {
  final String name;
  final String type;
  final LatLng position;
  final double distanceMeters;
  final String? address;

  SanctuaryLocation({
    required this.name,
    required this.type,
    required this.position,
    required this.distanceMeters,
    this.address,
  });
}

class OverpassService {
  static const String _overpassEndpoint = 'https://overpass-api.de/api/interpreter';

  /// Fetches nearby police stations, hospitals, and shelters using the Overpass API.
  static Future<List<SanctuaryLocation>> fetchNearbySanctuaries(
    double lat,
    double lon, {
    double radiusMeters = 10000,
  }) async {
    // Construct the Overpass QL query
    final String query = '''
      [out:json][timeout:25];
      (
        node["amenity"="police"](around:$radiusMeters,$lat,$lon);
        way["amenity"="police"](around:$radiusMeters,$lat,$lon);
        node["amenity"="hospital"](around:$radiusMeters,$lat,$lon);
        way["amenity"="hospital"](around:$radiusMeters,$lat,$lon);
        node["social_facility"="shelter"](around:$radiusMeters,$lat,$lon);
        way["social_facility"="shelter"](around:$radiusMeters,$lat,$lon);
      );
      out center;
    ''';

    try {
      final response = await http.post(
        Uri.parse(_overpassEndpoint),
        body: {'data': query},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List elements = data['elements'] ?? [];
        
        final List<SanctuaryLocation> sanctuaries = [];
        final Distance distanceCalc = const Distance();
        final userPos = LatLng(lat, lon);

        for (var el in elements) {
          final tags = el['tags'] ?? {};
          final name = tags['name'] ?? 'Unnamed Safe Space';
          
          // Determine type
          String type = 'shelter';
          if (tags['amenity'] == 'police') type = 'police';
          if (tags['amenity'] == 'hospital') type = 'hospital';

          // Extract coordinates (way elements use 'center' in Overpass when out center is specified)
          double elLat = el['lat'] ?? el['center']?['lat'] ?? 0.0;
          double elLon = el['lon'] ?? el['center']?['lon'] ?? 0.0;

          if (elLat == 0.0 || elLon == 0.0) continue;

          final pos = LatLng(elLat, elLon);
          final distance = distanceCalc.as(LengthUnit.Meter, userPos, pos);

          sanctuaries.add(
            SanctuaryLocation(
              name: name,
              type: type,
              position: pos,
              distanceMeters: distance,
              address: _buildAddress(tags),
            ),
          );
        }

        // Sort by closest distance
        sanctuaries.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
        return sanctuaries;
      } else {
        print('Overpass query failed with status: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching sanctuaries from Overpass: $e');
      return [];
    }
  }

  static String? _buildAddress(Map tags) {
    List<String> parts = [];
    if (tags['addr:street'] != null) parts.add(tags['addr:street']);
    if (tags['addr:city'] != null) parts.add(tags['addr:city']);
    return parts.isEmpty ? null : parts.join(', ');
  }
}
