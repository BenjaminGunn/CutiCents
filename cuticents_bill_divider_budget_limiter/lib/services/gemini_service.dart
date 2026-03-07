import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/trip.dart';
import '../models/itinerary.dart';
import '../models/activity.dart';
import 'dataset_service.dart';

class GeminiService {
  static const String _apiKey = 'AIzaSyCFJqQumVyMujU3dvG-xydKg4wUcZJUBEQ';

  late final GenerativeModel _model;
  final DatasetService _datasetService;

  GeminiService(this._datasetService) {
    _model = GenerativeModel(
      model: 'gemini-3.1-flash-lite-preview',
      apiKey: _apiKey,
    );
  }

  /// Generate an itinerary based on the trip details
  /// Returns a structured Itinerary object with days and activities
  Future<Itinerary> generateItinerary(Trip trip) async {
    // Ensure dataset is loaded
    if (!_datasetService.isLoaded) {
      await _datasetService.loadDatasets();
    }

    // Get trip duration
    final numberOfDays = _getTripDuration(trip);
    if (numberOfDays <= 0) {
      throw Exception('Trip must have valid start and end dates');
    }

    // Determine price class based on budget
    final priceClass = _determinePriceClass(trip.dailyBudget);

    // Get raw dataset
    final datasetString = await _datasetService.getRawDataForAI();

    // Build the prompt
    final prompt = _buildItineraryPrompt(
      trip: trip,
      numberOfDays: numberOfDays,
      priceClass: priceClass,
      datasetString: datasetString,
    );

    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        throw Exception('No response from AI');
      }

      // Parse the JSON response into an Itinerary
      return _parseItineraryResponse(responseText, trip);
    } catch (e) {
      throw Exception('Error generating itinerary: $e');
    }
  }

  int _getTripDuration(Trip trip) {
    if (trip.startDate == null || trip.endDate == null) return 0;
    return trip.endDate!.difference(trip.startDate!).inDays + 1;
  }

  String _determinePriceClass(double dailyBudget) {
    // Rough estimation based on Malaysian travel costs
    if (dailyBudget >= 500) return 'Luxury';
    if (dailyBudget >= 200) return 'Middle Class';
    return 'Budget';
  }

  String _buildItineraryPrompt({
    required Trip trip,
    required int numberOfDays,
    required String priceClass,
    required String datasetString,
  }) {
    // Build preference strings
    final placePrefs = trip.placeCategories.isNotEmpty
        ? trip.placeCategories.join(', ')
        : 'Any';
    final hotelPrefs = trip.hotelPriceClass.isNotEmpty
        ? trip.hotelPriceClass
        : priceClass;
    final cuisinePrefs = trip.restaurantCuisines.isNotEmpty
        ? trip.restaurantCuisines.join(', ')
        : 'Any';
    final diningPrefs = trip.restaurantTypes.isNotEmpty
        ? trip.restaurantTypes.join(', ')
        : 'Any';
    final restaurantPricePrefs = trip.restaurantPriceClass.isNotEmpty
        ? trip.restaurantPriceClass
        : priceClass;

    return '''
You are a trip planning system. Generate a structured itinerary based on the user's trip details and the available dataset.

=== DATASET (ONLY USE ITEMS FROM THIS LIST) ===
$datasetString

=== TRIP DETAILS ===
- Destinations (States): ${trip.destinations.join(', ')}
- Duration: $numberOfDays days
- Total Budget: RM ${trip.totalBudget.toStringAsFixed(2)}
- Daily Budget: RM ${trip.dailyBudget.toStringAsFixed(2)}
- Number of Travelers: ${trip.numberOfTravelers}

=== USER PREFERENCES ===
PLACES:
- Preferred Categories: $placePrefs

HOTELS:
- Price Class: $hotelPrefs

RESTAURANTS:
- Preferred Cuisines: $cuisinePrefs
- Preferred Dining Types: $diningPrefs
- Price Class: $restaurantPricePrefs

=== INSTRUCTIONS ===
1. ONLY use places, hotels, and restaurants that exist in the dataset above.
2. ONLY select places from the user's chosen destinations (states).
3. Filter places by the user's preferred categories (e.g., if they want "Beach", only include places with "Beach" in their Category).
4. Select hotels matching the user's hotel price class preference.
5. Select restaurants matching the user's cuisine preferences, dining type preferences, and price class.
6. For hotels, prefer ones with "Nearby Spots" that match the places you're recommending.
7. Distribute activities logically across the days - morning activities, lunch, afternoon activities, dinner.
8. Include breakfast/lunch/dinner restaurant suggestions each day.

=== RESPONSE FORMAT ===
Respond ONLY with a valid JSON object in this exact format (no markdown, no explanation):
{
  "days": [
    {
      "dayNumber": 1,
      "activities": [
        {
          "name": "Place/Restaurant/Hotel name exactly as in dataset",
          "type": "attraction" | "restaurant" | "hotel",
          "location": "State name",
          "description": "Brief description of what to do here",
          "estimatedCost": 50.00,
          "suggestedTime": "09:00"
        }
      ]
    }
  ]
}

Generate the itinerary now:
''';
  }

  Itinerary _parseItineraryResponse(String responseText, Trip trip) {
    try {
      // Clean the response - remove markdown code blocks if present
      String cleanedResponse = responseText.trim();
      if (cleanedResponse.startsWith('```json')) {
        cleanedResponse = cleanedResponse.substring(7);
      } else if (cleanedResponse.startsWith('```')) {
        cleanedResponse = cleanedResponse.substring(3);
      }
      if (cleanedResponse.endsWith('```')) {
        cleanedResponse = cleanedResponse.substring(0, cleanedResponse.length - 3);
      }
      cleanedResponse = cleanedResponse.trim();

      final jsonData = json.decode(cleanedResponse) as Map<String, dynamic>;
      final daysJson = jsonData['days'] as List<dynamic>;

      final List<ItineraryDay> days = [];

      for (int i = 0; i < daysJson.length; i++) {
        final dayJson = daysJson[i] as Map<String, dynamic>;
        final activitiesJson = dayJson['activities'] as List<dynamic>;

        final List<Activity> activities = [];
        for (int j = 0; j < activitiesJson.length; j++) {
          final actMap = activitiesJson[j] as Map<String, dynamic>;

          // Parse time
          DateTime? time;
          if (actMap['suggestedTime'] != null) {
            final timeParts = actMap['suggestedTime'].toString().split(':');
            if (timeParts.length >= 2) {
              final hour = int.tryParse(timeParts[0]) ?? 9;
              final minute = int.tryParse(timeParts[1]) ?? 0;
              time = DateTime(
                trip.startDate!.year,
                trip.startDate!.month,
                trip.startDate!.day + i,
                hour,
                minute,
              );
            }
          }

          // Determine activity type
          ActivityType actType;
          switch (actMap['type']?.toString().toLowerCase()) {
            case 'restaurant':
              actType = ActivityType.restaurant;
              break;
            case 'hotel':
              actType = ActivityType.hotel;
              break;
            case 'attraction':
              actType = ActivityType.attraction;
              break;
            default:
              actType = ActivityType.other;
          }

          activities.add(Activity(
            id: 'act_${i}_${j}_${DateTime.now().millisecondsSinceEpoch}',
            name: actMap['name']?.toString() ?? '',
            location: actMap['location']?.toString() ?? '',
            description: actMap['description']?.toString(),
            time: time,
            cost: (actMap['estimatedCost'] ?? 0).toDouble(),
            type: actType,
          ));
        }

        final dayDate = trip.startDate!.add(Duration(days: i));

        days.add(ItineraryDay(
          id: 'day_${i + 1}_${DateTime.now().millisecondsSinceEpoch}',
          date: dayDate,
          dayNumber: i + 1,
          activities: activities,
        ));
      }

      return Itinerary(
        id: 'itinerary_${DateTime.now().millisecondsSinceEpoch}',
        tripId: trip.id,
        days: days,
      );
    } catch (e) {
      throw Exception('Failed to parse AI response: $e');
    }
  }
}
