import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/activity.dart';
import '../../models/location.dart';
import '../../models/itinerary.dart';
import '../../services/google_places_service.dart';
import '../../theme/app_theme.dart';
import 'place_details_screen.dart';

class LocationsMapScreen extends StatefulWidget {
  final List<Location> locations;
  final Function(Activity activity, String dayId)? onActivityAdded;
  final List<ItineraryDay>? days;
  final String? selectedDayId;

  const LocationsMapScreen({
    super.key,
    required this.locations,
    this.onActivityAdded,
    this.days,
    this.selectedDayId,
  });

  @override
  State<LocationsMapScreen> createState() => _LocationsMapScreenState();
}

class _LocationsMapScreenState extends State<LocationsMapScreen> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final GooglePlacesService _placesService = GooglePlacesService();

  @override
  void initState() {
    super.initState();
    _buildMarkers();
  }

  @override
  void didUpdateWidget(LocationsMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locations != widget.locations) {
      _buildMarkers();
    }
  }

  void _buildMarkers() {
    _markers.clear();

    for (final location in widget.locations) {
      if (location.latitude != null && location.longitude != null) {
        _markers.add(
          Marker(
            markerId: MarkerId(location.id),
            position: LatLng(location.latitude!, location.longitude!),
            infoWindow: InfoWindow(
              title: location.name,
              snippet: location.address,
            ),
            onTap: () => _onMarkerTapped(location),
          ),
        );
      }
    }

    setState(() {});
  }

  void _onMarkerTapped(Location location) {
    _showLocationBottomSheet(location);
  }

  void _showLocationBottomSheet(Location location) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _LocationBottomSheet(
        location: location,
        placesService: _placesService,
        onViewDetails: () {
          Navigator.pop(context);
          _navigateToDetails(location);
        },
        onAddToItinerary: widget.onActivityAdded != null && widget.days != null
            ? () {
                Navigator.pop(context);
                _addToItinerary(location);
              }
            : null,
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

  void _addToItinerary(Location location) {
    if (widget.days == null || widget.days!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add dates to your trip first')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Add to which day?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...widget.days!.map((day) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: widget.selectedDayId == day.id
                        ? AppTheme.primaryBlue
                        : AppTheme.background,
                    child: Text(
                      '${day.dayNumber}',
                      style: TextStyle(
                        color: widget.selectedDayId == day.id
                            ? Colors.white
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  title: Text('Day ${day.dayNumber}'),
                  subtitle: Text(day.dateString),
                  onTap: () {
                    Navigator.pop(context);
                    _showTimePickerAndAdd(location, day.id);
                  },
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _showTimePickerAndAdd(Location location, String dayId) async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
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

    if (pickedTime != null && widget.onActivityAdded != null) {
      final now = DateTime.now();
      final activityTime = DateTime(
        now.year,
        now.month,
        now.day,
        pickedTime.hour,
        pickedTime.minute,
      );

      final activity = location.toActivity(time: activityTime);
      widget.onActivityAdded!(activity, dayId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${location.name} added to itinerary')),
        );
      }
    }
  }

  LatLng _getInitialPosition() {
    // If we have locations, center on the first one
    for (final location in widget.locations) {
      if (location.latitude != null && location.longitude != null) {
        return LatLng(location.latitude!, location.longitude!);
      }
    }
    // Default to Kuala Lumpur, Malaysia
    return const LatLng(3.1390, 101.6869);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Map View',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${widget.locations.length} locations',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: widget.locations.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off_outlined,
                    size: 64,
                    color: AppTheme.textMuted,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No locations to display',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Search for places to see them on the map',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            )
          : GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _getInitialPosition(),
                zoom: 12,
              ),
              markers: _markers,
              onMapCreated: (controller) {
                _mapController = controller;
                _fitBoundsToMarkers();
              },
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: true,
              mapToolbarEnabled: true,
            ),
    );
  }

  void _fitBoundsToMarkers() {
    if (_markers.isEmpty || _mapController == null) return;

    if (_markers.length == 1) {
      final marker = _markers.first;
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(marker.position, 15),
      );
      return;
    }

    double minLat = 90;
    double maxLat = -90;
    double minLng = 180;
    double maxLng = -180;

    for (final marker in _markers) {
      if (marker.position.latitude < minLat) minLat = marker.position.latitude;
      if (marker.position.latitude > maxLat) maxLat = marker.position.latitude;
      if (marker.position.longitude < minLng) minLng = marker.position.longitude;
      if (marker.position.longitude > maxLng) maxLng = marker.position.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50, // padding
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}

class _LocationBottomSheet extends StatelessWidget {
  final Location location;
  final GooglePlacesService placesService;
  final VoidCallback onViewDetails;
  final VoidCallback? onAddToItinerary;

  const _LocationBottomSheet({
    required this.location,
    required this.placesService,
    required this.onViewDetails,
    this.onAddToItinerary,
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

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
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

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photo
                if (location.photoReference != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      placesService.getPhotoUrl(location.photoReference!),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 150,
                        color: AppTheme.background,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          size: 48,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                // Name and rating
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        location.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    if (location.rating != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              location.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (location.userRatingsTotal != null) ...[
                              const SizedBox(width: 4),
                              Text(
                                '(${location.userRatingsTotal})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 8),

                // Address
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: AppTheme.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        location.address,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Type badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    _typeLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onViewDetails,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('View Details'),
                      ),
                    ),
                    if (onAddToItinerary != null) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onAddToItinerary,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Add to Itinerary'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}
