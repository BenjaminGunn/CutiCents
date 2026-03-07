import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../viewmodels/trip_viewmodel.dart';
import '../../viewmodels/user_viewmodel.dart';
import '../../theme/app_theme.dart';
import 'trip_details_screen.dart';

class CreateTripScreen extends StatefulWidget {
  const CreateTripScreen({super.key});

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  int _currentStep = 0;
  final PageController _pageController = PageController();

  // Step 1: Basic Information
  final TextEditingController _tripNameController = TextEditingController();
  final TextEditingController _travelersController = TextEditingController(text: '1');
  final TextEditingController _totalBudgetController = TextEditingController();
  final TextEditingController _dailyBudgetController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  // Step 2: Destinations
  final List<String> _selectedDestinations = [];
  final List<String> _malaysianStates = [
    'Johor',
    'Kedah',
    'Kelantan',
    'Melaka',
    'Negeri Sembilan',
    'Pahang',
    'Penang',
    'Perak',
    'Perlis',
    'Sabah',
    'Sarawak',
    'Selangor',
    'Terengganu',
    'Kuala Lumpur',
    'Labuan',
    'Putrajaya',
  ];

  // Step 3: Trip Preferences (Dataset-based)
  final List<String> _selectedPlaceCategories = [];
  String? _selectedHotelPriceClass;
  final List<String> _selectedRestaurantCuisines = [];
  final List<String> _selectedRestaurantTypes = [];
  String? _selectedRestaurantPriceClass;

  // Place categories from dataset
  final List<String> _placeCategories = [
    'Landmark',
    'Sightseeing',
    'Religious',
    'Heritage',
    'Food',
    'Cultural',
    'Nature',
    'Adventure',
    'Shopping',
    'Theme Park',
    'Beach',
    'Museum',
    'Wildlife',
    'Photography',
    'Family',
    'Scenic',
    'Island',
    'Diving',
    'Hiking',
  ];

  // Hotel price classes from dataset
  final List<String> _hotelPriceClasses = [
    'Luxury',
    'Middle Class',
    'Budget',
  ];

  // Restaurant cuisines from dataset
  final List<String> _restaurantCuisines = [
    'Malaysian',
    'Chinese',
    'Western',
    'Japanese',
    'Indian',
    'Fusion',
    'Peranakan',
    'International',
    'Italian',
  ];

  // Restaurant types from dataset
  final List<String> _restaurantTypes = [
    'Fine Dining',
    'Casual Dining',
    'Buffet',
    'Cafe',
    'Street Food',
  ];

  // Restaurant price classes from dataset
  final List<String> _restaurantPriceClasses = [
    'Luxury',
    'Middle Class',
    'Budget',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _tripNameController.dispose();
    _travelersController.dispose();
    _totalBudgetController.dispose();
    _dailyBudgetController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _createTrip();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? _startDate ?? DateTime.now()),
      firstDate: isStartDate ? DateTime.now() : (_startDate ?? DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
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
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _createTrip() {
    final tripViewModel = context.read<TripViewModel>();
    final userViewModel = context.read<UserViewModel>();
    final currentUser = userViewModel.currentUser;

    if (currentUser == null) return;

    // Determine trip status based on dates
    TripStatus status = TripStatus.upcoming;
    final now = DateTime.now();
    if (_startDate != null && _endDate != null) {
      if (now.isAfter(_startDate!) && now.isBefore(_endDate!)) {
        status = TripStatus.ongoing;
      } else if (now.isAfter(_endDate!)) {
        status = TripStatus.completed;
      }
    }

    final trip = Trip(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _tripNameController.text,
      location: _selectedDestinations.isNotEmpty ? _selectedDestinations.first : '',
      totalBudget: double.tryParse(_totalBudgetController.text) ?? 0,
      dailyBudget: double.tryParse(_dailyBudgetController.text) ?? 0,
      inviteCode: tripViewModel.generateInviteCode(),
      memberIds: [currentUser.id],
      startDate: _startDate,
      endDate: _endDate,
      numberOfTravelers: int.tryParse(_travelersController.text) ?? 1,
      destinations: _selectedDestinations,
      tripType: '',
      interests: const [],
      placeCategories: _selectedPlaceCategories,
      hotelPriceClass: _selectedHotelPriceClass ?? '',
      restaurantCuisines: _selectedRestaurantCuisines,
      restaurantTypes: _selectedRestaurantTypes,
      restaurantPriceClass: _selectedRestaurantPriceClass ?? '',
      status: status,
    );

    tripViewModel.addTrip(trip);

    // Navigate to trip details screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TripDetailsScreen(
          trip: trip,
          isNewlyCreated: true,
        ),
      ),
    );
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
          onPressed: _previousStep,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create New Trip',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'Step ${_currentStep + 1} of 3',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Progress indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                _buildProgressSegment(0),
                const SizedBox(width: 8),
                _buildProgressSegment(1),
                const SizedBox(width: 8),
                _buildProgressSegment(2),
              ],
            ),
          ),
          // Page content
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1(),
                _buildStep2(),
                _buildStep3(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSegment(int index) {
    final isActive = index <= _currentStep;
    return Expanded(
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryBlue : AppTheme.divider,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  // Step 1: Basic Information
  Widget _buildStep1() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Basic Information',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tell us about your trip',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Trip Name
          _buildLabel('Trip Name'),
          const SizedBox(height: 8),
          TextField(
            controller: _tripNameController,
            decoration: InputDecoration(
              hintText: 'e.g., Penang Food Trip',
              filled: true,
              fillColor: AppTheme.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Date Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Start Date'),
                    const SizedBox(height: 8),
                    _buildDateField(
                      date: _startDate,
                      onTap: () => _selectDate(context, true),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('End Date'),
                    const SizedBox(height: 8),
                    _buildDateField(
                      date: _endDate,
                      onTap: () => _selectDate(context, false),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Number of Travelers
          _buildLabel('Number of Travelers'),
          const SizedBox(height: 8),
          TextField(
            controller: _travelersController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.person_outline, color: AppTheme.textSecondary),
              filled: true,
              fillColor: AppTheme.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Total Budget
          _buildLabel('Total Budget (RM)'),
          const SizedBox(height: 8),
          TextField(
            controller: _totalBudgetController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'e.g., 1500',
              prefixIcon: const Icon(Icons.attach_money, color: AppTheme.textSecondary),
              filled: true,
              fillColor: AppTheme.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Daily Budget
          _buildLabel('Daily Budget (RM)'),
          const SizedBox(height: 8),
          TextField(
            controller: _dailyBudgetController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'e.g., 300',
              prefixIcon: const Icon(Icons.attach_money, color: AppTheme.textSecondary),
              filled: true,
              fillColor: AppTheme.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Budget per day for this trip',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 32),

          // Next Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _tripNameController.text.isNotEmpty ? _nextStep : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                disabledBackgroundColor: AppTheme.primaryBlue.withOpacity(0.5),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Next',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Step 2: Select Destinations
  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'Select Destinations',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Choose up to 3 states to visit.',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          // Destinations Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.8,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: _malaysianStates.length,
            itemBuilder: (context, index) {
              final state = _malaysianStates[index];
              final isSelected = _selectedDestinations.contains(state);
              return _buildSelectableChip(
                label: state,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedDestinations.remove(state);
                    } else if (_selectedDestinations.length < 3) {
                      _selectedDestinations.add(state);
                    }
                  });
                },
              );
            },
          ),
          const SizedBox(height: 32),
          // Next Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Next',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Step 3: Trip Preferences
  Widget _buildStep3() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trip Preferences',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Help us find the best spots for you',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Section 1: Place Categories
          _buildSectionHeader('Places to Visit', 'What kind of spots interest you?'),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2.5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _placeCategories.length,
            itemBuilder: (context, index) {
              final category = _placeCategories[index];
              final isSelected = _selectedPlaceCategories.contains(category);
              return _buildSelectableChip(
                label: category,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedPlaceCategories.remove(category);
                    } else {
                      _selectedPlaceCategories.add(category);
                    }
                  });
                },
              );
            },
          ),
          const SizedBox(height: 28),

          // Section 2: Hotel Preferences
          _buildSectionHeader('Hotel Preference', 'Select your preferred price range'),
          const SizedBox(height: 12),
          Row(
            children: _hotelPriceClasses.map((priceClass) {
              final isSelected = _selectedHotelPriceClass == priceClass;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: priceClass != _hotelPriceClasses.last ? 8 : 0,
                  ),
                  child: _buildPriceClassButton(
                    label: priceClass,
                    isSelected: isSelected,
                    onTap: () {
                      setState(() {
                        _selectedHotelPriceClass = priceClass;
                      });
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),

          // Section 3: Restaurant Preferences
          _buildSectionHeader('Restaurant Preferences', 'What would you like to eat?'),
          const SizedBox(height: 12),

          // Cuisines
          const Text(
            'Cuisines',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2.5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _restaurantCuisines.length,
            itemBuilder: (context, index) {
              final cuisine = _restaurantCuisines[index];
              final isSelected = _selectedRestaurantCuisines.contains(cuisine);
              return _buildSelectableChip(
                label: cuisine,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedRestaurantCuisines.remove(cuisine);
                    } else {
                      _selectedRestaurantCuisines.add(cuisine);
                    }
                  });
                },
              );
            },
          ),
          const SizedBox(height: 16),

          // Dining Types
          const Text(
            'Dining Style',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2.5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _restaurantTypes.length,
            itemBuilder: (context, index) {
              final type = _restaurantTypes[index];
              final isSelected = _selectedRestaurantTypes.contains(type);
              return _buildSelectableChip(
                label: type,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedRestaurantTypes.remove(type);
                    } else {
                      _selectedRestaurantTypes.add(type);
                    }
                  });
                },
              );
            },
          ),
          const SizedBox(height: 16),

          // Restaurant Price Range
          const Text(
            'Price Range',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: _restaurantPriceClasses.map((priceClass) {
              final isSelected = _selectedRestaurantPriceClass == priceClass;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: priceClass != _restaurantPriceClasses.last ? 8 : 0,
                  ),
                  child: _buildPriceClassButton(
                    label: priceClass,
                    isSelected: isSelected,
                    onTap: () {
                      setState(() {
                        _selectedRestaurantPriceClass = priceClass;
                      });
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          // Create Trip Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _createTrip,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Create Trip',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceClassButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : AppTheme.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected ? Colors.white : AppTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildDateField({DateTime? date, required VoidCallback onTap}) {
    final hasDate = date != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasDate
                    ? '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}'
                    : 'mm/ dd/ yyyy',
                style: TextStyle(
                  fontSize: 14,
                  color: hasDate ? AppTheme.textPrimary : AppTheme.textMuted,
                ),
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectableChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue.withOpacity(0.1) : AppTheme.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  }
