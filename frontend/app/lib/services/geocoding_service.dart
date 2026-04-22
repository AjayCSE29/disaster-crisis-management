import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class GeocodingService {
  static final GeocodingService _instance = GeocodingService._internal();
  static const String _nominatimUrl = 'https://nominatim.openstreetmap.org';

  factory GeocodingService() {
    return _instance;
  }

  GeocodingService._internal();

  /// Get address from coordinates using OpenStreetMap Nominatim
  /// Free service, no API key required
  Future<String?> getAddressFromCoordinates(LatLng location) async {
    try {
      final url = Uri.parse(
        '$_nominatimUrl/reverse?format=json&lat=${location.latitude}&lon=${location.longitude}',
      );

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'ai-crisis-assist/1.0',
        },
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException('Geocoding request timed out'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        
        // Try to get a readable address from the response
        String? address;
        
        if (json['address'] != null) {
          final addr = json['address'];
          
          // Build address from components
          final parts = <String>[];
          
          if (addr['road'] != null) parts.add(addr['road']);
          if (addr['house_number'] != null && addr['road'] != null) {
            parts[parts.length - 1] = '${addr['house_number']} ${parts.last}';
          }
          if (addr['city'] != null) parts.add(addr['city']);
          if (addr['state'] != null) parts.add(addr['state']);
          if (addr['country'] != null) parts.add(addr['country']);
          
          address = parts.join(', ');
        }
        
        // Fallback to display_name
        if (address == null || address.isEmpty) {
          address = json['display_name'] ?? 'Location';
        }
        
        return address;
      }
      
      return null;
    } catch (e) {
      print('Error getting address: $e');
      return null;
    }
  }

  /// Get coordinates from address using OpenStreetMap Nominatim
  Future<LatLng?> getCoordinatesFromAddress(String address) async {
    try {
      final url = Uri.parse(
        '$_nominatimUrl/search?format=json&q=${Uri.encodeComponent(address)}&limit=1',
      );

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'ai-crisis-assist/1.0',
        },
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException('Geocoding request timed out'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as List;
        
        if (json.isNotEmpty) {
          final result = json.first;
          final lat = double.parse(result['lat'].toString());
          final lng = double.parse(result['lon'].toString());
          return LatLng(lat, lng);
        }
      }
      
      return null;
    } catch (e) {
      print('Error getting coordinates: $e');
      return null;
    }
  }

  /// Format coordinates as a shortened address
  String formatCoordinates(LatLng location) {
    return '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}';
  }
}
