import 'activity.dart';

class ItineraryDay {
  final String id;
  final DateTime date;
  final int dayNumber;
  final List<Activity> activities;
  final double dailySpent;

  ItineraryDay({
    required this.id,
    required this.date,
    required this.dayNumber,
    this.activities = const [],
    this.dailySpent = 0,
  });

  double get totalCost => activities.fold(0, (sum, a) => sum + a.cost);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'dayNumber': dayNumber,
      'activities': activities.map((a) => a.toMap()).toList(),
      'dailySpent': dailySpent,
    };
  }

  factory ItineraryDay.fromMap(Map<String, dynamic> map) {
    return ItineraryDay(
      id: map['id'] ?? '',
      date: DateTime.parse(map['date']),
      dayNumber: map['dayNumber'] ?? 1,
      activities: (map['activities'] as List<dynamic>?)
              ?.map((a) => Activity.fromMap(a))
              .toList() ??
          [],
      dailySpent: (map['dailySpent'] ?? 0).toDouble(),
    );
  }

  ItineraryDay copyWith({
    String? id,
    DateTime? date,
    int? dayNumber,
    List<Activity>? activities,
    double? dailySpent,
  }) {
    return ItineraryDay(
      id: id ?? this.id,
      date: date ?? this.date,
      dayNumber: dayNumber ?? this.dayNumber,
      activities: activities ?? this.activities,
      dailySpent: dailySpent ?? this.dailySpent,
    );
  }

  String get dateString {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class Itinerary {
  final String id;
  final String tripId;
  final List<ItineraryDay> days;

  Itinerary({
    required this.id,
    required this.tripId,
    this.days = const [],
  });

  double get totalSpent => days.fold(0, (sum, d) => sum + d.totalCost);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'days': days.map((d) => d.toMap()).toList(),
    };
  }

  factory Itinerary.fromMap(Map<String, dynamic> map) {
    return Itinerary(
      id: map['id'] ?? '',
      tripId: map['tripId'] ?? '',
      days: (map['days'] as List<dynamic>?)
              ?.map((d) => ItineraryDay.fromMap(d))
              .toList() ??
          [],
    );
  }

  Itinerary copyWith({
    String? id,
    String? tripId,
    List<ItineraryDay>? days,
  }) {
    return Itinerary(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      days: days ?? this.days,
    );
  }
}
