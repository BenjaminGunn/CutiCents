import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/activity.dart';
import '../models/location.dart';
import '../models/place_review.dart';

class PlaceDetails {
  final Location location;
  final List<PlaceReview> reviews;
  final String? formattedPhoneNumber;
  final String? website;
  final List<String>? weekdayText;

  PlaceDetails({
    required this.location,
    required this.reviews,
    this.formattedPhoneNumber,
    this.website,
    this.weekdayText,
  });
}

class GooglePlacesService {
  // IMPORTANT: Replace with your actual API key from Google Cloud Console
  // For production, store this securely (e.g., environment variables, secure storage)
  static const String _apiKey = 'AIzaSyC_dw0HYxJ9y8Kxy_OScwI94d4EgYrIV9g';
  static const String _baseUrl = 'https://maps.googleapis.com/maps/api/place';

  /// Search for places using text query
  Future<List<Location>> searchPlaces(String query, {String? location}) async {
    if (query.isEmpty) return [];

    final params = {
      'query': query,
      'key': _apiKey,
    };

    if (location != null) {
      params['location'] = location;
      params['radius'] = '50000'; // 50km radius
    }

    final uri = Uri.parse('$_baseUrl/textsearch/json').replace(queryParameters: params);

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List<dynamic>? ?? [];

        return results.map((place) => _parsePlace(place)).toList();
      } else {
        throw Exception('Failed to search places: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error searching places: $e');
    }
  }

  /// Get detailed information about a place including reviews
  Future<PlaceDetails> getPlaceDetails(String placeId) async {
    final params = {
      'place_id': placeId,
      'fields': 'name,formatted_address,geometry,rating,user_ratings_total,'
          'reviews,photos,opening_hours,formatted_phone_number,website,types,price_level',
      'key': _apiKey,
    };

    final uri = Uri.parse('$_baseUrl/details/json').replace(queryParameters: params);

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];

        if (result == null) {
          throw Exception('Place not found');
        }

        final location = _parsePlaceDetails(result, placeId);
        final reviews = _parseReviews(result['reviews'] as List<dynamic>?);

        return PlaceDetails(
          location: location,
          reviews: reviews,
          formattedPhoneNumber: result['formatted_phone_number'],
          website: result['website'],
          weekdayText: result['opening_hours']?['weekday_text']?.cast<String>(),
        );
      } else {
        throw Exception('Failed to get place details: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting place details: $e');
    }
  }

  /// Get the URL for a place photo
  String getPhotoUrl(String photoReference, {int maxWidth = 400}) {
    return '$_baseUrl/photo?maxwidth=$maxWidth&photo_reference=$photoReference&key=$_apiKey';
  }

  /// Parse a place from text search results
  Location _parsePlace(Map<String, dynamic> place) {
    final geometry = place['geometry']?['location'];
    final photos = place['photos'] as List<dynamic>?;

    // Determine activity type based on place types
    final types = (place['types'] as List<dynamic>?)?.cast<String>() ?? [];
    final activityType = _determineActivityType(types);

    return Location(
      id: place['place_id'] ?? '',
      name: place['name'] ?? '',
      address: place['formatted_address'] ?? '',
      city: _extractCity(place['formatted_address'] ?? ''),
      rating: place['rating']?.toDouble(),
      type: activityType,
      latitude: geometry?['lat']?.toDouble(),
      longitude: geometry?['lng']?.toDouble(),
      placeId: place['place_id'],
      photoReference: photos?.isNotEmpty == true ? photos![0]['photo_reference'] : null,
      userRatingsTotal: place['user_ratings_total'],
    );
  }

  /// Parse detailed place information
  Location _parsePlaceDetails(Map<String, dynamic> result, String placeId) {
    final geometry = result['geometry']?['location'];
    final photos = result['photos'] as List<dynamic>?;
    final types = (result['types'] as List<dynamic>?)?.cast<String>() ?? [];
    final activityType = _determineActivityType(types);

    // Get opening hours if available
    String? openingHours;
    if (result['opening_hours'] != null) {
      final weekdayText = result['opening_hours']['weekday_text'] as List<dynamic>?;
      if (weekdayText != null && weekdayText.isNotEmpty) {
        // Get today's hours
        final today = DateTime.now().weekday - 1; // 0-6, Monday-Sunday
        if (today < weekdayText.length) {
          openingHours = weekdayText[today].toString();
        }
      }
    }

    return Location(
      id: placeId,
      name: result['name'] ?? '',
      address: result['formatted_address'] ?? '',
      city: _extractCity(result['formatted_address'] ?? ''),
      rating: result['rating']?.toDouble(),
      type: activityType,
      openingHours: openingHours,
      latitude: geometry?['lat']?.toDouble(),
      longitude: geometry?['lng']?.toDouble(),
      placeId: placeId,
      photoReference: photos?.isNotEmpty == true ? photos![0]['photo_reference'] : null,
      userRatingsTotal: result['user_ratings_total'],
      phoneNumber: result['formatted_phone_number'],
      website: result['website'],
    );
  }

  /// Parse reviews from API response
  List<PlaceReview> _parseReviews(List<dynamic>? reviewsData) {
    if (reviewsData == null) return [];

    return reviewsData.map((review) => PlaceReview.fromMap(review)).toList();
  }

  /// Determine activity type based on Google place types
  ActivityType _determineActivityType(List<String> types) {
    if (types.any((t) => t.contains('restaurant') || t.contains('food') || t.contains('cafe'))) {
      return ActivityType.restaurant;
    }
    if (types.any((t) => t.contains('lodging') || t.contains('hotel'))) {
      return ActivityType.hotel;
    }
    if (types.any((t) =>
        t.contains('tourist_attraction') ||
        t.contains('museum') ||
        t.contains('park') ||
        t.contains('point_of_interest'))) {
      return ActivityType.attraction;
    }
    return ActivityType.other;
  }

  /// Extract city from formatted address
  String? _extractCity(String address) {
    if (address.isEmpty) return null;
    final parts = address.split(',');
    if (parts.length >= 2) {
      // Usually city is the second-to-last or third-to-last part
      return parts[parts.length - 2].trim();
    }
    return null;
  }
}
