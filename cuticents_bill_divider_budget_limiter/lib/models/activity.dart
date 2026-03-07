enum ActivityType { attraction, restaurant, hotel, other }

class Activity {
  final String id;
  final String name;
  final String location;
  final String? description;
  final String? personalNotes;
  final DateTime? time;
  final double cost;
  final ActivityType type;
  final double? rating;
  final String? openingHours;

  Activity({
    required this.id,
    required this.name,
    this.location = '',
    this.description,
    this.personalNotes,
    this.time,
    this.cost = 0,
    this.type = ActivityType.other,
    this.rating,
    this.openingHours,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'description': description,
      'personalNotes': personalNotes,
      'time': time?.toIso8601String(),
      'cost': cost,
      'type': type.name,
      'rating': rating,
      'openingHours': openingHours,
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      description: map['description'],
      personalNotes: map['personalNotes'],
      time: map['time'] != null ? DateTime.parse(map['time']) : null,
      cost: (map['cost'] ?? 0).toDouble(),
      type: ActivityType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => ActivityType.other,
      ),
      rating: map['rating']?.toDouble(),
      openingHours: map['openingHours'],
    );
  }

  Activity copyWith({
    String? id,
    String? name,
    String? location,
    String? description,
    String? personalNotes,
    DateTime? time,
    double? cost,
    ActivityType? type,
    double? rating,
    String? openingHours,
  }) {
    return Activity(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      description: description ?? this.description,
      personalNotes: personalNotes ?? this.personalNotes,
      time: time ?? this.time,
      cost: cost ?? this.cost,
      type: type ?? this.type,
      rating: rating ?? this.rating,
      openingHours: openingHours ?? this.openingHours,
    );
  }

  String get timeString {
    if (time == null) return '';
    final hour = time!.hour;
    final minute = time!.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}
