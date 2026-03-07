import 'category.dart';

enum TripStatus { upcoming, ongoing, completed }

class Trip {
  final String id;
  final String name;
  final String location;
  final double totalBudget;
  final double dailyBudget;
  final String inviteCode;
  final List<String> memberIds;
  final bool isRosterLocked;
  final TripStatus status;
  final List<CategoryBudget> categoryBudgets;
  final double totalSpent;
  final DateTime? startDate;
  final DateTime? endDate;
  final int numberOfTravelers;
  final List<String> destinations;
  final String tripType;
  final List<String> interests;
  // Dataset-based preferences
  final List<String> placeCategories;
  final String hotelPriceClass;
  final List<String> restaurantCuisines;
  final List<String> restaurantTypes;
  final String restaurantPriceClass;

  Trip({
    required this.id,
    required this.name,
    this.location = '',
    required this.totalBudget,
    this.dailyBudget = 0,
    required this.inviteCode,
    required this.memberIds,
    this.isRosterLocked = false,
    this.status = TripStatus.upcoming,
    this.categoryBudgets = const [],
    this.totalSpent = 0,
    this.startDate,
    this.endDate,
    this.numberOfTravelers = 1,
    this.destinations = const [],
    this.tripType = '',
    this.interests = const [],
    this.placeCategories = const [],
    this.hotelPriceClass = '',
    this.restaurantCuisines = const [],
    this.restaurantTypes = const [],
    this.restaurantPriceClass = '',
  });

  double get budgetPercentUsed =>
      totalBudget > 0 ? (totalSpent / totalBudget) * 100 : 0;

  double get remainingBudget => totalBudget - totalSpent;

  double get unallocatedBudget {
    final allocated = categoryBudgets.fold<double>(
      0,
      (sum, cat) => sum + cat.limit,
    );
    return totalBudget - allocated;
  }

  /// Calculate trip completion percentage based on dates
  double get completionPercentage {
    if (startDate == null || endDate == null) return 0;
    if (status == TripStatus.completed) return 100;
    if (status == TripStatus.upcoming) return 0;

    final now = DateTime.now();
    if (now.isBefore(startDate!)) return 0;
    if (now.isAfter(endDate!)) return 100;

    final totalDays = endDate!.difference(startDate!).inDays;
    if (totalDays <= 0) return 100;

    final daysPassed = now.difference(startDate!).inDays;
    return (daysPassed / totalDays * 100).clamp(0, 100);
  }

  /// Get formatted date range string
  String get dateRangeString {
    if (startDate == null || endDate == null) return '';
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[startDate!.month - 1]} ${startDate!.day} - ${months[endDate!.month - 1]} ${endDate!.day}';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'totalBudget': totalBudget,
      'dailyBudget': dailyBudget,
      'inviteCode': inviteCode,
      'memberIds': memberIds,
      'isRosterLocked': isRosterLocked,
      'status': status.name,
      'categoryBudgets': categoryBudgets.map((c) => c.toMap()).toList(),
      'totalSpent': totalSpent,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'numberOfTravelers': numberOfTravelers,
      'destinations': destinations,
      'tripType': tripType,
      'interests': interests,
      'placeCategories': placeCategories,
      'hotelPriceClass': hotelPriceClass,
      'restaurantCuisines': restaurantCuisines,
      'restaurantTypes': restaurantTypes,
      'restaurantPriceClass': restaurantPriceClass,
    };
  }

  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      totalBudget: (map['totalBudget'] ?? 0).toDouble(),
      dailyBudget: (map['dailyBudget'] ?? 0).toDouble(),
      inviteCode: map['inviteCode'] ?? '',
      memberIds: List<String>.from(map['memberIds'] ?? []),
      isRosterLocked: map['isRosterLocked'] ?? false,
      status: TripStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TripStatus.upcoming,
      ),
      categoryBudgets: (map['categoryBudgets'] as List<dynamic>?)
              ?.map((c) => CategoryBudget.fromMap(c))
              .toList() ??
          [],
      totalSpent: (map['totalSpent'] ?? 0).toDouble(),
      startDate: map['startDate'] != null ? DateTime.parse(map['startDate']) : null,
      endDate: map['endDate'] != null ? DateTime.parse(map['endDate']) : null,
      numberOfTravelers: map['numberOfTravelers'] ?? 1,
      destinations: List<String>.from(map['destinations'] ?? []),
      tripType: map['tripType'] ?? '',
      interests: List<String>.from(map['interests'] ?? []),
      placeCategories: List<String>.from(map['placeCategories'] ?? []),
      hotelPriceClass: map['hotelPriceClass'] ?? '',
      restaurantCuisines: List<String>.from(map['restaurantCuisines'] ?? []),
      restaurantTypes: List<String>.from(map['restaurantTypes'] ?? []),
      restaurantPriceClass: map['restaurantPriceClass'] ?? '',
    );
  }

  Trip copyWith({
    String? id,
    String? name,
    String? location,
    double? totalBudget,
    double? dailyBudget,
    String? inviteCode,
    List<String>? memberIds,
    bool? isRosterLocked,
    TripStatus? status,
    List<CategoryBudget>? categoryBudgets,
    double? totalSpent,
    DateTime? startDate,
    DateTime? endDate,
    int? numberOfTravelers,
    List<String>? destinations,
    String? tripType,
    List<String>? interests,
    List<String>? placeCategories,
    String? hotelPriceClass,
    List<String>? restaurantCuisines,
    List<String>? restaurantTypes,
    String? restaurantPriceClass,
  }) {
    return Trip(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      totalBudget: totalBudget ?? this.totalBudget,
      dailyBudget: dailyBudget ?? this.dailyBudget,
      inviteCode: inviteCode ?? this.inviteCode,
      memberIds: memberIds ?? this.memberIds,
      isRosterLocked: isRosterLocked ?? this.isRosterLocked,
      status: status ?? this.status,
      categoryBudgets: categoryBudgets ?? this.categoryBudgets,
      totalSpent: totalSpent ?? this.totalSpent,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      numberOfTravelers: numberOfTravelers ?? this.numberOfTravelers,
      destinations: destinations ?? this.destinations,
      tripType: tripType ?? this.tripType,
      interests: interests ?? this.interests,
      placeCategories: placeCategories ?? this.placeCategories,
      hotelPriceClass: hotelPriceClass ?? this.hotelPriceClass,
      restaurantCuisines: restaurantCuisines ?? this.restaurantCuisines,
      restaurantTypes: restaurantTypes ?? this.restaurantTypes,
      restaurantPriceClass: restaurantPriceClass ?? this.restaurantPriceClass,
    );
  }
}
