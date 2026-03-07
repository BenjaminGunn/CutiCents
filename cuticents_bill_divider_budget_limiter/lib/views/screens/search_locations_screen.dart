import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity.dart';
import '../../models/location.dart';
import '../../models/itinerary.dart';
import '../../models/trip.dart';
import '../../services/google_places_service.dart';
import '../../viewmodels/trip_viewmodel.dart';
import '../../viewmodels/itinerary_viewmodel.dart';
import '../../theme/app_theme.dart';
import 'locations_map_screen.dart';
import 'place_details_screen.dart';

class SearchLocationsScreen extends StatefulWidget {
  final Function(Activity activity, String dayId) onActivityAdded;
  final List<ItineraryDay> days;
  final String? selectedDayId;
  final bool showAppBar;

  const SearchLocationsScreen({
    super.key,
    required this.onActivityAdded,
    required this.days,
    this.selectedDayId,
    this.showAppBar = true,
  });

  @override
  State<SearchLocationsScreen> createState() => _SearchLocationsScreenState();
}

class _SearchLocationsScreenState extends State<SearchLocationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GooglePlacesService _placesService = GooglePlacesService();

  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Attractions', 'Restaurants', 'Hotels'];

  List<Location> _searchResults = [];
  List<Location> _featuredLocations = [];
  bool _isLoading = false;
  bool _isLoadingFeatured = true;
  String? _error;
  Timer? _debounceTimer;

  // Featured search queries for Malaysian tourism
  final List<Map<String, dynamic>> _featuredQueries = [
    // Attractions
    {'query': 'tourist attractions in Kuala Lumpur', 'type': ActivityType.attraction},
    {'query': 'tourist spots in Melaka', 'type': ActivityType.attraction},
    {'query': 'things to do in Penang', 'type': ActivityType.attraction},
    {'query': 'attractions in Langkawi', 'type': ActivityType.attraction},
    {'query': 'museums in Malaysia', 'type': ActivityType.attraction},
    // Restaurants
    {'query': 'best restaurants in Penang', 'type': ActivityType.restaurant},
    {'query': 'cafes in Kuala Lumpur', 'type': ActivityType.restaurant},
    {'query': 'restaurants in Melaka', 'type': ActivityType.restaurant},
    {'query': 'food in Langkawi', 'type': ActivityType.restaurant},
    // Hotels
    {'query': 'hotels in Langkawi', 'type': ActivityType.hotel},
    {'query': 'hotels in Kuala Lumpur', 'type': ActivityType.hotel},
    {'query': 'resorts in Penang', 'type': ActivityType.hotel},
    {'query': 'hotels in Melaka', 'type': ActivityType.hotel},
  ];

  @override
  void initState() {
    super.initState();
    _loadFeaturedLocations();
  }

  Future<void> _loadFeaturedLocations() async {
    if (!mounted) return;
    setState(() {
      _isLoadingFeatured = true;
      _error = null;
    });

    try {
      final List<Location> allFeatured = [];

      // Fetch from multiple queries to get variety
      for (final queryData in _featuredQueries) {
        if (!mounted) return;
        try {
          final results = await _placesService.searchPlaces(queryData['query']);
          // Take top 10 from each query for more options
          allFeatured.addAll(results.take(10));
        } catch (e) {
          // Continue with other queries if one fails
        }
      }

      // Remove duplicates based on placeId
      final seen = <String>{};
      final uniqueLocations = allFeatured.where((loc) {
        if (loc.placeId == null) return true;
        if (seen.contains(loc.placeId)) return false;
        seen.add(loc.placeId!);
        return true;
      }).toList();

      if (!mounted) return;
      setState(() {
        _featuredLocations = uniqueLocations;
        _isLoadingFeatured = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingFeatured = false;
        _error = 'Could not load featured places. Check your internet connection.';
      });
    }
  }

  List<Location> get _displayedLocations {
    List<Location> locations = _searchResults.isEmpty && _searchController.text.isEmpty
        ? _featuredLocations
        : _searchResults;

    // Filter by type
    if (_selectedFilter != 'All') {
      ActivityType? type;
      switch (_selectedFilter) {
        case 'Attractions':
          type = ActivityType.attraction;
          break;
        case 'Restaurants':
          type = ActivityType.restaurant;
          break;
        case 'Hotels':
          type = ActivityType.hotel;
          break;
      }
      if (type != null) {
        locations = locations.where((l) => l.type == type).toList();
      }
    }

    return locations;
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();

    if (query.isEmpty) {
      if (!mounted) return;
      setState(() {
        _searchResults = [];
        _error = null;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        _searchPlaces(query);
      }
    });
  }

  Future<void> _searchPlaces(String query) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await _placesService.searchPlaces(query);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
        // Fall back to filtering featured data
        final queryLower = query.toLowerCase();
        _searchResults = _featuredLocations.where((l) =>
            l.name.toLowerCase().contains(queryLower) ||
            (l.city?.toLowerCase().contains(queryLower) ?? false) ||
            (l.address.toLowerCase().contains(queryLower))).toList();
      });
    }
  }

  void _navigateToMapView() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LocationsMapScreen(
          locations: _displayedLocations,
          onActivityAdded: widget.onActivityAdded,
          days: widget.days,
          selectedDayId: widget.selectedDayId,
        ),
      ),
    );
  }

  void _navigateToDetails(Location location) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PlaceDetailsScreen(
          location: location,
          onActivityAdded: widget.onActivityAdded,
          days: widget.days,
          selectedDayId: widget.selectedDayId,
        ),
      ),
    );
  }

  // Build categorized recommendations when showing featured places
  Widget _buildCategorizedRecommendations() {
    // If a specific filter is selected, show only that category
    if (_selectedFilter != 'All') {
      return _buildFilteredCategoryList();
    }

    // Show all categories in sections
    final attractions = _featuredLocations
        .where((l) => l.type == ActivityType.attraction)
        .toList();
    final restaurants = _featuredLocations
        .where((l) => l.type == ActivityType.restaurant)
        .toList();
    final hotels = _featuredLocations
        .where((l) => l.type == ActivityType.hotel)
        .toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // Attractions Section
        if (attractions.isNotEmpty) ...[
          _buildCategoryHeader(
            'Attractions',
            Icons.place,
            AppTheme.primaryBlue,
            attractions.length,
          ),
          const SizedBox(height: 8),
          ...attractions.map((location) => _LocationCard(
                location: location,
                placesService: _placesService,
                onTap: () => _navigateToDetails(location),
                onAddToItinerary: () => _addToItinerary(location),
              )),
          const SizedBox(height: 16),
        ],

        // Restaurants Section
        if (restaurants.isNotEmpty) ...[
          _buildCategoryHeader(
            'Restaurants',
            Icons.restaurant,
            Colors.orange,
            restaurants.length,
          ),
          const SizedBox(height: 8),
          ...restaurants.map((location) => _LocationCard(
                location: location,
                placesService: _placesService,
                onTap: () => _navigateToDetails(location),
                onAddToItinerary: () => _addToItinerary(location),
              )),
          const SizedBox(height: 16),
        ],

        // Hotels Section
        if (hotels.isNotEmpty) ...[
          _buildCategoryHeader(
            'Hotels',
            Icons.hotel,
            Colors.purple,
            hotels.length,
          ),
          const SizedBox(height: 8),
          ...hotels.map((location) => _LocationCard(
                location: location,
                placesService: _placesService,
                onTap: () => _navigateToDetails(location),
                onAddToItinerary: () => _addToItinerary(location),
              )),
        ],

        const SizedBox(height: 16),
      ],
    );
  }

  // Build filtered list for a specific category
  Widget _buildFilteredCategoryList() {
    final locations = _displayedLocations;

    IconData icon;
    Color color;
    String title;

    switch (_selectedFilter) {
      case 'Attractions':
        icon = Icons.place;
        color = AppTheme.primaryBlue;
        title = 'Attractions';
        break;
      case 'Restaurants':
        icon = Icons.restaurant;
        color = Colors.orange;
        title = 'Restaurants';
        break;
      case 'Hotels':
        icon = Icons.hotel;
        color = Colors.purple;
        title = 'Hotels';
        break;
      default:
        icon = Icons.star_rounded;
        color = Colors.amber;
        title = 'Featured Places';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildCategoryHeader(title, icon, color, locations.length),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: locations.length,
            itemBuilder: (context, index) {
              final location = locations[index];
              return _LocationCard(
                location: location,
                placesService: _placesService,
                onTap: () => _navigateToDetails(location),
                onAddToItinerary: () => _addToItinerary(location),
              );
            },
          ),
        ),
      ],
    );
  }

  // Build category section header
  Widget _buildCategoryHeader(String title, IconData icon, Color color, int count) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const Spacer(),
        Text(
          '$count places',
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  // Build search results list
  Widget _buildSearchResults() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _displayedLocations.length,
      itemBuilder: (context, index) {
        final location = _displayedLocations[index];
        return _LocationCard(
          location: location,
          placesService: _placesService,
          onTap: () => _navigateToDetails(location),
          onAddToItinerary: () => _addToItinerary(location),
        );
      },
    );
  }

  void _addToItinerary(Location location) {
    // Get trips from TripViewModel
    final tripViewModel = Provider.of<TripViewModel>(context, listen: false);
    final allTrips = tripViewModel.trips;

    // Filter ongoing and upcoming trips
    final ongoingTrips = allTrips.where((t) => t.status == TripStatus.ongoing).toList();
    final upcomingTrips = allTrips.where((t) => t.status == TripStatus.upcoming).toList();

    if (ongoingTrips.isEmpty && upcomingTrips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active trips found. Create a trip first!')),
      );
      return;
    }

    // Show trip selection bottom sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TripSelectionSheet(
        ongoingTrips: ongoingTrips,
        upcomingTrips: upcomingTrips,
        onTripSelected: (trip) {
          Navigator.pop(context);
          _showItineraryForTrip(location, trip);
        },
      ),
    );
  }

  void _showItineraryForTrip(Location location, Trip trip) {
    // Get the itinerary from ItineraryViewModel if available
    final itineraryViewModel = Provider.of<ItineraryViewModel>(context, listen: false);
    final currentItinerary = itineraryViewModel.currentItinerary;

    // Use existing itinerary days if they match this trip, otherwise generate new ones
    List<ItineraryDay> days;
    if (currentItinerary != null && currentItinerary.tripId == trip.id) {
      days = currentItinerary.days;
    } else {
      days = _generateItineraryDays(trip);
    }

    if (days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This trip has no dates set. Please add dates first.')),
      );
      return;
    }

    // Show itinerary selection bottom sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ItinerarySelectionSheet(
        trip: trip,
        days: days,
        locationName: location.name,
        onDayAndTimeSelected: (dayId, time) {
          Navigator.pop(context);
          _addActivityToTrip(location, trip, dayId, time);
        },
      ),
    );
  }

  List<ItineraryDay> _generateItineraryDays(Trip trip) {
    if (trip.startDate == null || trip.endDate == null) {
      return [];
    }

    final days = <ItineraryDay>[];
    var currentDate = trip.startDate!;
    var dayNumber = 1;

    while (!currentDate.isAfter(trip.endDate!)) {
      days.add(ItineraryDay(
        id: 'day_${trip.id}_$dayNumber',
        date: currentDate,
        dayNumber: dayNumber,
        activities: [],
      ));
      currentDate = currentDate.add(const Duration(days: 1));
      dayNumber++;
    }

    return days;
  }

  void _addActivityToTrip(Location location, Trip trip, String dayId, TimeOfDay time) {
    // Find the day to get the correct date
    final days = _generateItineraryDays(trip);
    final selectedDay = days.firstWhere(
      (d) => d.id == dayId,
      orElse: () => days.first,
    );

    final activityTime = DateTime(
      selectedDay.date.year,
      selectedDay.date.month,
      selectedDay.date.day,
      time.hour,
      time.minute,
    );

    final activity = location.toActivity(time: activityTime);

    // Add activity to the itinerary
    try {
      final itineraryViewModel = Provider.of<ItineraryViewModel>(context, listen: false);

      // Check if this is the current trip's itinerary, if so use the callback
      final currentItinerary = itineraryViewModel.currentItinerary;
      if (currentItinerary != null && currentItinerary.tripId == trip.id) {
        // Use the existing callback for the current trip
        widget.onActivityAdded(activity, dayId);
      } else {
        // For a different trip, we need to:
        // 1. Save the current itinerary state
        // 2. Initialize and add to the new trip
        // 3. Restore the original itinerary
        final originalItinerary = currentItinerary;

        // Initialize for the target trip and add the activity
        itineraryViewModel.initializeForTrip(trip);
        itineraryViewModel.addActivity(dayId, activity);

        // Restore the original itinerary so the current view isn't broken
        if (originalItinerary != null) {
          itineraryViewModel.setItinerary(originalItinerary);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${location.name} added to ${trip.name}'),
            backgroundColor: AppTheme.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding activity: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: AppTheme.background,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.chevron_left, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text(
                'Search Locations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.map_outlined),
                  onPressed: _displayedLocations.isNotEmpty ? _navigateToMapView : null,
                  tooltip: 'View on Map',
                ),
              ],
            )
          : null,
      body: Column(
        children: [
          // Title when used as a tab
          if (!widget.showAppBar)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Search Locations',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.map_outlined, color: AppTheme.primaryBlue),
                    onPressed: _displayedLocations.isNotEmpty ? _navigateToMapView : null,
                    tooltip: 'View on Map',
                  ),
                ],
              ),
            ),

          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search attractions, restaurants...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppTheme.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchResults = [];
                            _error = null;
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: _onSearchChanged,
            ),
          ),

          // Filter chips
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = filter == _selectedFilter;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryBlue : AppTheme.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? AppTheme.primaryBlue : AppTheme.divider,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Loading indicator
          if (_isLoading || _isLoadingFeatured)
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Loading featured places...',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          // Error message (only show if we have no results)
          else if (_error != null && _searchResults.isEmpty && _featuredLocations.isEmpty)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 64,
                        color: AppTheme.textMuted,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Could not load places',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error ?? 'Check your internet connection',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _loadFeaturedLocations,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          // Results list
          else
            Expanded(
              child: _displayedLocations.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.search_off_outlined,
                            size: 64,
                            color: AppTheme.textMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchController.text.isEmpty
                                ? 'No places available'
                                : 'No locations found',
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _searchController.text.isEmpty
                      ? _buildCategorizedRecommendations()
                      : _buildSearchResults(),
            ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  final Location location;
  final GooglePlacesService placesService;
  final VoidCallback onTap;
  final VoidCallback onAddToItinerary;

  const _LocationCard({
    required this.location,
    required this.placesService,
    required this.onTap,
    required this.onAddToItinerary,
  });

  String get _typeLabel {
    switch (location.type) {
      case ActivityType.attraction:
        return 'Attraction';
      case ActivityType.restaurant:
        return 'Restaurant';
      case ActivityType.hotel:
        return 'Hotel';
      case ActivityType.other:
        return 'Other';
    }
  }

  Color get _typeColor {
    switch (location.type) {
      case ActivityType.attraction:
        return AppTheme.primaryBlue;
      case ActivityType.restaurant:
        return Colors.orange;
      case ActivityType.hotel:
        return Colors.purple;
      case ActivityType.other:
        return AppTheme.textSecondary;
    }
  }

  IconData get _typeIcon {
    switch (location.type) {
      case ActivityType.attraction:
        return Icons.place;
      case ActivityType.restaurant:
        return Icons.restaurant;
      case ActivityType.hotel:
        return Icons.hotel;
      case ActivityType.other:
        return Icons.location_on;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo (if available) or Type Icon Header
            if (location.photoReference != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Image.network(
                  placesService.getPhotoUrl(location.photoReference!),
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _buildIconHeader(),
                ),
              )
            else
              _buildIconHeader(),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and rating/price
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          location.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (location.rating != null)
                        Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 16),
                            const SizedBox(width: 2),
                            Text(
                              location.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        )
                      else if (location.priceClass != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getPriceClassColor(location.priceClass!).withAlpha(25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            location.priceClass!,
                            style: TextStyle(
                              fontSize: 11,
                              color: _getPriceClassColor(location.priceClass!),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Location (State)
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location.city ?? location.address,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Nearby spots (for hotels/restaurants)
                  if (location.address.isNotEmpty && location.address != location.city) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.near_me_outlined, size: 14, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Near: ${location.address}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Tags row (Type, Category/Cuisine)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      // Type badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _typeColor.withAlpha(25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_typeIcon, size: 12, color: _typeColor),
                            const SizedBox(width: 4),
                            Text(
                              _typeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: _typeColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Category badge (for attractions)
                      if (location.category != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppTheme.divider),
                          ),
                          child: Text(
                            location.category!.split(';').first.trim(),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      // Cuisine badge (for restaurants)
                      if (location.cuisine != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha(25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            location.cuisine!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onTap,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: const BorderSide(color: AppTheme.primaryBlue),
                          ),
                          child: const Text('View Details'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onAddToItinerary,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconHeader() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: _typeColor.withAlpha(25),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Center(
        child: Icon(
          _typeIcon,
          size: 28,
          color: _typeColor,
        ),
      ),
    );
  }

  Color _getPriceClassColor(String priceClass) {
    switch (priceClass.toLowerCase()) {
      case 'luxury':
        return Colors.amber.shade700;
      case 'middle class':
        return Colors.green;
      case 'budget':
        return AppTheme.primaryBlue;
      default:
        return AppTheme.textSecondary;
    }
  }
}

// Trip Selection Bottom Sheet
class _TripSelectionSheet extends StatelessWidget {
  final List<Trip> ongoingTrips;
  final List<Trip> upcomingTrips;
  final Function(Trip) onTripSelected;

  const _TripSelectionSheet({
    required this.ongoingTrips,
    required this.upcomingTrips,
    required this.onTripSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Select a Trip',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const Divider(height: 1),
          // Trip lists
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                // Ongoing Trips Section
                if (ongoingTrips.isNotEmpty) ...[
                  _buildSectionHeader('Ongoing Trips', Icons.play_circle_filled, Colors.green),
                  ...ongoingTrips.map((trip) => _buildTripTile(trip, context)),
                ],
                // Upcoming Trips Section
                if (upcomingTrips.isNotEmpty) ...[
                  _buildSectionHeader('Upcoming Trips', Icons.schedule, AppTheme.primaryBlue),
                  ...upcomingTrips.map((trip) => _buildTripTile(trip, context)),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripTile(Trip trip, BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppTheme.primaryBlue.withAlpha(25),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.luggage, color: AppTheme.primaryBlue),
      ),
      title: Text(
        trip.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (trip.destinations.isNotEmpty)
            Text(
              trip.destinations.join(', '),
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (trip.startDate != null && trip.endDate != null)
            Text(
              trip.dateRangeString,
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right, color: AppTheme.textMuted),
      onTap: () => onTripSelected(trip),
    );
  }
}

// Itinerary Selection Bottom Sheet
class _ItinerarySelectionSheet extends StatefulWidget {
  final Trip trip;
  final List<ItineraryDay> days;
  final String locationName;
  final Function(String dayId, TimeOfDay time) onDayAndTimeSelected;

  const _ItinerarySelectionSheet({
    required this.trip,
    required this.days,
    required this.locationName,
    required this.onDayAndTimeSelected,
  });

  @override
  State<_ItinerarySelectionSheet> createState() => _ItinerarySelectionSheetState();
}

class _ItinerarySelectionSheetState extends State<_ItinerarySelectionSheet> {
  String? _selectedDayId;
  TimeOfDay _selectedTime = TimeOfDay.now();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  widget.trip.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Adding: ${widget.locationName}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Instructions
          Container(
            padding: const EdgeInsets.all(12),
            color: AppTheme.background,
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: AppTheme.textSecondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Select a day, then choose the time',
                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          // Days list
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: widget.days.length,
              itemBuilder: (context, index) {
                final day = widget.days[index];
                final isSelected = _selectedDayId == day.id;
                final isToday = _isToday(day.date);
                final activities = day.activities;
                final hasActivities = activities.isNotEmpty;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDayId = day.id;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryBlue.withAlpha(25) : AppTheme.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppTheme.primaryBlue : AppTheme.divider,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Day header
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              // Date box
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isSelected ? AppTheme.primaryBlue : AppTheme.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${day.date.day}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      _getMonthAbbr(day.date.month),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isSelected ? Colors.white70 : AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Day info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Day ${day.dayNumber}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                          ),
                                        ),
                                        if (isToday) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.green.withAlpha(25),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'Today',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.green,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (hasActivities) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryBlue.withAlpha(25),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '${activities.length} ${activities.length == 1 ? 'activity' : 'activities'}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: AppTheme.primaryBlue,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatDate(day.date),
                                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              // Selection indicator
                              isSelected
                                  ? const Icon(Icons.check_circle, color: AppTheme.primaryBlue)
                                  : const Icon(Icons.circle_outlined, color: AppTheme.divider),
                            ],
                          ),
                        ),
                        // Activities summary (if any)
                        if (hasActivities) ...[
                          const Divider(height: 1, indent: 12, endIndent: 12),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ...activities.take(3).map((activity) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _getActivityIcon(activity.type),
                                        size: 14,
                                        color: _getActivityColor(activity.type),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          activity.name,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (activity.time != null) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          _formatTime(activity.time!),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textMuted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                )),
                                if (activities.length > 3)
                                  Text(
                                    '+${activities.length - 3} more',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Time picker and confirm button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Time selector
                  InkWell(
                    onTap: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: _selectedTime,
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: AppTheme.primaryBlue,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (time != null) {
                        setState(() {
                          _selectedTime = time;
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.divider),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time, color: AppTheme.primaryBlue),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Time',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                              Text(
                                _selectedTime.format(context),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          const Icon(Icons.edit, size: 18, color: AppTheme.textMuted),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Confirm button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _selectedDayId != null
                          ? () => widget.onDayAndTimeSelected(_selectedDayId!, _selectedTime)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        disabledBackgroundColor: AppTheme.divider,
                      ),
                      child: const Text(
                        'Add to Itinerary',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  String _getMonthAbbr(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  String _formatDate(DateTime date) {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June',
                    'July', 'August', 'September', 'October', 'November', 'December'];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  IconData _getActivityIcon(ActivityType type) {
    switch (type) {
      case ActivityType.attraction:
        return Icons.place;
      case ActivityType.restaurant:
        return Icons.restaurant;
      case ActivityType.hotel:
        return Icons.hotel;
      case ActivityType.other:
        return Icons.location_on;
    }
  }

  Color _getActivityColor(ActivityType type) {
    switch (type) {
      case ActivityType.attraction:
        return AppTheme.primaryBlue;
      case ActivityType.restaurant:
        return Colors.orange;
      case ActivityType.hotel:
        return Colors.purple;
      case ActivityType.other:
        return AppTheme.textSecondary;
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}
