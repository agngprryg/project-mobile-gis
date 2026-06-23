import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';

class SearchResult {
  final String displayName;
  final LatLng position;

  SearchResult({required this.displayName, required this.position});

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      displayName: json['display_name'] ?? '',
      position: LatLng(
        double.parse(json['lat']),
        double.parse(json['lon']),
      ),
    );
  }
}

class GeocodingService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org/search';

  static Future<List<SearchResult>> searchLocation(String query) async {
    if (query.trim().isEmpty) return [];

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'q': query,
      'format': 'json',
      'limit': '5',
      'countrycodes': 'id',
      'accept-language': 'id',
    });

    try {
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'LongsorGIS/1.0'},
      );

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        return data.map((item) => SearchResult.fromJson(item)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Geocoding error: $e');
      return [];
    }
  }
}
