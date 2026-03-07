import 'package:flutter/services.dart';
import 'package:csv/csv.dart';

class Place {
  final int code;
  final String state;
  final String name;
  final String category;

  Place({
    required this.code,
    required this.state,
    required this.name,
    required this.category,
  });

  factory Place.fromCsvRow(List<dynamic> row) {
    return Place(
      code: int.tryParse(row[0].toString()) ?? 0,
      state: row[1].toString(),
      name: row[2].toString(),
      category: row[3].toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'code': code,
    'state': state,
    'name': name,
    'category': category,
  };
}

class Hotel {
  final int numbering;
  final String state;
  final String name;
  final String nearbySpots;
  final String priceClass;

  Hotel({
    required this.numbering,
    required this.state,
    required this.name,
    required this.nearbySpots,
    required this.priceClass,
  });

  factory Hotel.fromCsvRow(List<dynamic> row) {
    return Hotel(
      numbering: int.tryParse(row[0].toString()) ?? 0,
      state: row[1].toString(),
      name: row[2].toString(),
      nearbySpots: row[3].toString(),
      priceClass: row[4].toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'numbering': numbering,
    'state': state,
    'name': name,
    'nearbySpots': nearbySpots,
    'priceClass': priceClass,
  };
}

class Restaurant {
  final int numbering;
  final String state;
  final String name;
  final String nearbySpots;
  final String cuisine;
  final String type;
  final String priceClass;

  Restaurant({
    required this.numbering,
    required this.state,
    required this.name,
    required this.nearbySpots,
    required this.cuisine,
    required this.type,
    required this.priceClass,
  });

  factory Restaurant.fromCsvRow(List<dynamic> row) {
    return Restaurant(
      numbering: int.tryParse(row[0].toString()) ?? 0,
      state: row[1].toString(),
      name: row[2].toString(),
      nearbySpots: row[3].toString(),
      cuisine: row[4].toString(),
      type: row[5].toString(),
      priceClass: row[6].toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'numbering': numbering,
    'state': state,
    'name': name,
    'nearbySpots': nearbySpots,
    'cuisine': cuisine,
    'type': type,
    'priceClass': priceClass,
  };
}

class DatasetService {
  List<Place> _places = [];
  List<Hotel> _hotels = [];
  List<Restaurant> _restaurants = [];

  bool _isLoaded = false;

  List<Place> get places => _places;
  List<Hotel> get hotels => _hotels;
  List<Restaurant> get restaurants => _restaurants;
  bool get isLoaded => _isLoaded;

  /// Load all datasets from assets
  Future<void> loadDatasets() async {
    if (_isLoaded) return;

    await Future.wait([
      _loadPlaces(),
      _loadHotels(),
      _loadRestaurants(),
    ]);

    _isLoaded = true;
  }

  Future<void> _loadPlaces() async {
    final csvString = await rootBundle.loadString('assets/dataset/places.csv');
    final rows = const CsvToListConverter().convert(csvString);

    // Skip header row
    _places = rows.skip(1).map((row) => Place.fromCsvRow(row)).toList();
  }

  Future<void> _loadHotels() async {
    final csvString = await rootBundle.loadString('assets/dataset/hotels.csv');
    final rows = const CsvToListConverter().convert(csvString);

    // Skip header row
    _hotels = rows.skip(1).map((row) => Hotel.fromCsvRow(row)).toList();
  }

  Future<void> _loadRestaurants() async {
    final csvString = await rootBundle.loadString('assets/dataset/restaurants.csv');
    final rows = const CsvToListConverter().convert(csvString);

    // Skip header row
    _restaurants = rows.skip(1).map((row) => Restaurant.fromCsvRow(row)).toList();
  }

  /// Get all unique states from the dataset
  List<String> getStates() {
    final states = <String>{};
    states.addAll(_places.map((p) => p.state));
    states.addAll(_hotels.map((h) => h.state));
    states.addAll(_restaurants.map((r) => r.state));
    return states.toList()..sort();
  }

  /// Get all unique categories from places
  List<String> getCategories() {
    final categories = <String>{};
    for (final place in _places) {
      categories.addAll(place.category.split('; '));
    }
    return categories.toList()..sort();
  }

  /// Get all unique cuisines from restaurants
  List<String> getCuisines() {
    return _restaurants.map((r) => r.cuisine).toSet().toList()..sort();
  }

  /// Get all unique price classes
  List<String> getPriceClasses() {
    final classes = <String>{};
    classes.addAll(_hotels.map((h) => h.priceClass));
    classes.addAll(_restaurants.map((r) => r.priceClass));
    return classes.toList()..sort();
  }

  /// Get the raw CSV data as a string for AI processing
  Future<String> getRawDataForAI() async {
    final placesCSV = await rootBundle.loadString('assets/dataset/places.csv');
    final hotelsCSV = await rootBundle.loadString('assets/dataset/hotels.csv');
    final restaurantsCSV = await rootBundle.loadString('assets/dataset/restaurants.csv');

    return '''
=== TOURIST PLACES ===
$placesCSV

=== HOTELS ===
$hotelsCSV

=== RESTAURANTS ===
$restaurantsCSV
''';
  }
}
