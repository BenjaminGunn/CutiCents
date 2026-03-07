import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../models/activity.dart';
import '../../models/location.dart';
import '../../models/itinerary.dart';
import '../../models/place_review.dart';
import '../../models/trip.dart';
import '../../services/google_places_service.dart';
import '../../viewmodels/trip_viewmodel.dart';
import '../../viewmodels/itinerary_viewmodel.dart';
import '../../theme/app_theme.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final Location location;
  final Function(Activity activity, String dayId)? onActivityAdded;
  final List<ItineraryDay>? days;
  final String? selectedDayId;

  const PlaceDetailsScreen({
    super.key,
    required this.location,
    this.onActivityAdded,
    this.days,
    this.selectedDayId,
  });

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  final GooglePlacesService _placesService = GooglePlacesService();
  PlaceDetails? _placeDetails;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPlaceDetails();
  }

  Future<void> _loadPlaceDetails() async {
    // If no placeId, just use the dataset info we already have
    if (widget.location.placeId == null) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final details = await _placesService.getPlaceDetails(widget.location.placeId!);

      // Merge the original location data with fetched details
      // This ensures we don't lose photoReference or other data if the details API doesn't return them
      final mergedLocation = details.location.copyWith(
        photoReference: details.location.photoReference ?? widget.location.photoReference,
        imageUrl: details.location.imageUrl ?? widget.location.imageUrl,
        category: details.location.category ?? widget.location.category,
        cuisine: details.location.cuisine ?? widget.location.cuisine,
        priceClass: details.location.priceClass ?? widget.location.priceClass,
      );

      if (!mounted) return;
      setState(() {
        _placeDetails = PlaceDetails(
          location: mergedLocation,
          reviews: details.reviews,
          formattedPhoneNumber: details.formattedPhoneNumber,
          website: details.website,
          weekdayText: details.weekdayText,
        );
        _isLoading = false;
      });
    } catch (e) {
      // If Google Places fails, still show dataset info without error
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _addToItinerary() {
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
          _showItineraryForTrip(trip);
        },
      ),
    );
  }

  void _showItineraryForTrip(Trip trip) {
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

    final location = _placeDetails?.location ?? widget.location;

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
          _addActivityToTrip(trip, dayId, time);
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

  void _addActivityToTrip(Trip trip, String dayId, TimeOfDay time) {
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

    final location = _placeDetails?.location ?? widget.location;
    final activity = location.toActivity(time: activityTime);

    try {
      final itineraryViewModel = Provider.of<ItineraryViewModel>(context, listen: false);
      final currentItinerary = itineraryViewModel.currentItinerary;

      // Check if this is the current trip's itinerary
      if (currentItinerary != null && currentItinerary.tripId == trip.id) {
        // Use the existing callback for the current trip
        if (widget.onActivityAdded != null) {
          widget.onActivityAdded!(activity, dayId);
        }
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
  Widget build(BuildContext context) {
    final location = _placeDetails?.location ?? widget.location;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorView()
              : _buildContent(location),
      bottomNavigationBar: widget.onActivityAdded != null && widget.days != null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _addToItinerary,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Add to Itinerary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.error,
            ),
            const SizedBox(height: 16),
            const Text(
              'Failed to load place details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Unknown error',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _loadPlaceDetails();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(Location location) {
    return CustomScrollView(
      slivers: [
        // Header with photo
        SliverAppBar(
          expandedHeight: 250,
          pinned: true,
          backgroundColor: AppTheme.white,
          leading: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chevron_left, color: AppTheme.textPrimary),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: _buildHeaderImage(location),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name and rating
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        location.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    if (location.rating != null) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 20),
                            const SizedBox(width: 4),
                            Text(
                              location.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                if (location.userRatingsTotal != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${location.userRatingsTotal} reviews',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Type badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _getTypeLabel(location.type),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Info section
                _buildInfoSection(location),

                const SizedBox(height: 24),

                // Map preview
                _buildMapPreview(location),

                const SizedBox(height: 24),

                // Reviews section
                _buildReviewsSection(),

                const SizedBox(height: 100), // Bottom padding for button
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderImage(Location location) {
    // Try photoReference first (Google Places API)
    if (location.photoReference != null) {
      return Image.network(
        _placesService.getPhotoUrl(location.photoReference!, maxWidth: 800),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          // If photoReference fails, try imageUrl or show placeholder
          if (location.imageUrl != null) {
            return Image.network(
              location.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildPlaceholderImage(location),
            );
          }
          return _buildPlaceholderImage(location);
        },
      );
    }

    // Try imageUrl as fallback
    if (location.imageUrl != null) {
      return Image.network(
        location.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholderImage(location),
      );
    }

    // No image available, show placeholder
    return _buildPlaceholderImage(location);
  }

  Widget _buildPlaceholderImage(Location location) {
    final color = _getTypeColor(location.type);
    return Container(
      color: color.withOpacity(0.1),
      child: Center(
        child: Icon(
          _getTypeIcon(location.type),
          size: 64,
          color: color,
        ),
      ),
    );
  }

  Color _getTypeColor(ActivityType type) {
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

  IconData _getTypeIcon(ActivityType type) {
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

  Widget _buildInfoSection(Location location) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Address
          _buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: location.address.isNotEmpty ? location.address : (location.city ?? 'Malaysia'),
          ),

          // Category (for attractions)
          if (location.category != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.category_outlined,
              label: 'Category',
              value: location.category!,
            ),
          ],

          // Cuisine (for restaurants)
          if (location.cuisine != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.restaurant_outlined,
              label: 'Cuisine',
              value: location.cuisine!,
            ),
          ],

          // Price Class (for hotels/restaurants)
          if (location.priceClass != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.attach_money_outlined,
              label: 'Price Class',
              value: location.priceClass!,
            ),
          ],

          // Opening hours
          if (location.openingHours != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.access_time_outlined,
              label: 'Hours',
              value: location.openingHours!,
            ),
          ],

          // Phone
          if (_placeDetails?.formattedPhoneNumber != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: _placeDetails!.formattedPhoneNumber!,
            ),
          ],

          // Website
          if (_placeDetails?.website != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.language_outlined,
              label: 'Website',
              value: _placeDetails!.website!,
              maxLines: 1,
            ),
          ],

          // Weekly hours
          if (_placeDetails?.weekdayText != null &&
              _placeDetails!.weekdayText!.isNotEmpty) ...[
            const Divider(height: 24),
            const Text(
              'Weekly Hours',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...(_placeDetails!.weekdayText!.map((day) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    day,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ))),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    int maxLines = 3,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryBlue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textPrimary,
                ),
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapPreview(Location location) {
    if (location.latitude == null || location.longitude == null) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(location.latitude!, location.longitude!),
          zoom: 15,
        ),
        markers: {
          Marker(
            markerId: const MarkerId('location'),
            position: LatLng(location.latitude!, location.longitude!),
          ),
        },
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
        myLocationButtonEnabled: false,
        scrollGesturesEnabled: false,
        rotateGesturesEnabled: false,
        tiltGesturesEnabled: false,
        zoomGesturesEnabled: false,
      ),
    );
  }

  Widget _buildReviewsSection() {
    final reviews = _placeDetails?.reviews ?? [];

    if (reviews.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reviews',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            SizedBox(height: 16),
            Center(
              child: Text(
                'No reviews available',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Reviews',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                '${reviews.length} reviews',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...reviews.take(5).map((review) => _buildReviewCard(review)),
        ],
      ),
    );
  }

  Widget _buildReviewCard(PlaceReview review) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author info
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
                backgroundImage: review.authorPhotoUrl != null
                    ? NetworkImage(review.authorPhotoUrl!)
                    : null,
                child: review.authorPhotoUrl == null
                    ? Text(
                        review.authorName.isNotEmpty
                            ? review.authorName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.authorName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        // Star rating
                        Row(
                          children: List.generate(5, (index) {
                            return Icon(
                              index < review.rating.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 14,
                              color: Colors.amber,
                            );
                          }),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          review.relativeTime,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Review text
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.text,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1),
        ],
      ),
    );
  }

  String _getTypeLabel(ActivityType type) {
    switch (type) {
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
                                          _formatActivityTime(activity.time!),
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

  String _formatActivityTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}
