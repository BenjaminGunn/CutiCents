import 'activity.dart';
import 'place_review.dart';

class Location {
  final String id;
  final String name;
  final String address;
  final String? city;
  final String? state;
  final double? rating;
  final ActivityType type;
  final String? openingHours;
  final double? estimatedCost;
  final String? imageUrl;
  final double? latitude;
  final double? longitude;
  final String? placeId;
  final String? photoReference;
  final List<PlaceReview>? reviews;
  final int? userRatingsTotal;
  final String? phoneNumber;
  final String? website;
  // Dataset-specific fields
  final String? category;
  final String? cuisine;
  final String? priceClass;

  Location({
    required this.id,
    required this.name,
    this.address = '',
    this.city,
    this.state,
    this.rating,
    this.type = ActivityType.attraction,
    this.openingHours,
    this.estimatedCost,
    this.imageUrl,
    this.latitude,
    this.longitude,
    this.placeId,
    this.photoReference,
    this.reviews,
    this.userRatingsTotal,
    this.phoneNumber,
    this.website,
    this.category,
    this.cuisine,
    this.priceClass,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'city': city,
      'state': state,
      'rating': rating,
      'type': type.name,
      'openingHours': openingHours,
      'estimatedCost': estimatedCost,
      'imageUrl': imageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'placeId': placeId,
      'photoReference': photoReference,
      'reviews': reviews?.map((r) => r.toMap()).toList(),
      'userRatingsTotal': userRatingsTotal,
      'phoneNumber': phoneNumber,
      'website': website,
      'category': category,
      'cuisine': cuisine,
      'priceClass': priceClass,
    };
  }

  factory Location.fromMap(Map<String, dynamic> map) {
    return Location(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      city: map['city'],
      state: map['state'],
      rating: map['rating']?.toDouble(),
      type: ActivityType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => ActivityType.attraction,
      ),
      openingHours: map['openingHours'],
      estimatedCost: map['estimatedCost']?.toDouble(),
      imageUrl: map['imageUrl'],
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      placeId: map['placeId'],
      photoReference: map['photoReference'],
      reviews: map['reviews'] != null
          ? (map['reviews'] as List)
              .map((r) => PlaceReview.fromMap(r as Map<String, dynamic>))
              .toList()
          : null,
      userRatingsTotal: map['userRatingsTotal'],
      phoneNumber: map['phoneNumber'],
      website: map['website'],
      category: map['category'],
      cuisine: map['cuisine'],
      priceClass: map['priceClass'],
    );
  }

  Location copyWith({
    String? id,
    String? name,
    String? address,
    String? city,
    String? state,
    double? rating,
    ActivityType? type,
    String? openingHours,
    double? estimatedCost,
    String? imageUrl,
    double? latitude,
    double? longitude,
    String? placeId,
    String? photoReference,
    List<PlaceReview>? reviews,
    int? userRatingsTotal,
    String? phoneNumber,
    String? website,
    String? category,
    String? cuisine,
    String? priceClass,
  }) {
    return Location(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      rating: rating ?? this.rating,
      type: type ?? this.type,
      openingHours: openingHours ?? this.openingHours,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      imageUrl: imageUrl ?? this.imageUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      placeId: placeId ?? this.placeId,
      photoReference: photoReference ?? this.photoReference,
      reviews: reviews ?? this.reviews,
      userRatingsTotal: userRatingsTotal ?? this.userRatingsTotal,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      website: website ?? this.website,
      category: category ?? this.category,
      cuisine: cuisine ?? this.cuisine,
      priceClass: priceClass ?? this.priceClass,
    );
  }

  /// Convert location to an activity
  Activity toActivity({DateTime? time}) {
    return Activity(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      location: '$address${city != null ? ', $city' : ''}',
      cost: estimatedCost ?? 0,
      type: type,
      rating: rating,
      openingHours: openingHours,
      time: time,
    );
  }
}
