import 'package:flutter/foundation.dart';
import '../models/activity.dart';
import '../models/itinerary.dart';
import '../models/trip.dart';

class ItineraryViewModel extends ChangeNotifier {
  Itinerary? _currentItinerary;
  bool _isLoading = false;
  String? _errorMessage;

  Itinerary? get currentItinerary => _currentItinerary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  double get totalSpent => _currentItinerary?.totalSpent ?? 0;

  /// Initialize itinerary for a trip
  void initializeForTrip(Trip trip) {
    if (trip.startDate == null || trip.endDate == null) {
      _currentItinerary = Itinerary(
        id: 'itinerary_${trip.id}',
        tripId: trip.id,
        days: [],
      );
      notifyListeners();
      return;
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

    _currentItinerary = Itinerary(
      id: 'itinerary_${trip.id}',
      tripId: trip.id,
      days: days,
    );
    notifyListeners();
  }

  /// Add activity to a specific day
  void addActivity(String dayId, Activity activity) {
    if (_currentItinerary == null) return;

    final updatedDays = _currentItinerary!.days.map((day) {
      if (day.id == dayId) {
        return day.copyWith(
          activities: [...day.activities, activity],
        );
      }
      return day;
    }).toList();

    _currentItinerary = _currentItinerary!.copyWith(days: updatedDays);
    notifyListeners();
  }

  /// Remove activity from a day
  void removeActivity(String dayId, String activityId) {
    if (_currentItinerary == null) return;

    final updatedDays = _currentItinerary!.days.map((day) {
      if (day.id == dayId) {
        return day.copyWith(
          activities: day.activities.where((a) => a.id != activityId).toList(),
        );
      }
      return day;
    }).toList();

    _currentItinerary = _currentItinerary!.copyWith(days: updatedDays);
    notifyListeners();
  }

  /// Update an activity
  void updateActivity(String dayId, Activity updatedActivity) {
    if (_currentItinerary == null) return;

    final updatedDays = _currentItinerary!.days.map((day) {
      if (day.id == dayId) {
        return day.copyWith(
          activities: day.activities.map((a) {
            if (a.id == updatedActivity.id) return updatedActivity;
            return a;
          }).toList(),
        );
      }
      return day;
    }).toList();

    _currentItinerary = _currentItinerary!.copyWith(days: updatedDays);
    notifyListeners();
  }

  /// Reorder activities within a day
  void reorderActivities(String dayId, int oldIndex, int newIndex) {
    if (_currentItinerary == null) return;

    final updatedDays = _currentItinerary!.days.map((day) {
      if (day.id == dayId) {
        final activities = List<Activity>.from(day.activities);
        final item = activities.removeAt(oldIndex);
        activities.insert(newIndex, item);
        return day.copyWith(activities: activities);
      }
      return day;
    }).toList();

    _currentItinerary = _currentItinerary!.copyWith(days: updatedDays);
    notifyListeners();
  }

  /// Get activities for a specific day
  List<Activity> getActivitiesForDay(String dayId) {
    if (_currentItinerary == null) return [];
    final day = _currentItinerary!.days.firstWhere(
      (d) => d.id == dayId,
      orElse: () => ItineraryDay(
        id: '',
        date: DateTime.now(),
        dayNumber: 0,
      ),
    );
    return day.activities;
  }

  /// Get total cost for a specific day
  double getDayCost(String dayId) {
    if (_currentItinerary == null) return 0;
    final day = _currentItinerary!.days.firstWhere(
      (d) => d.id == dayId,
      orElse: () => ItineraryDay(
        id: '',
        date: DateTime.now(),
        dayNumber: 0,
      ),
    );
    return day.totalCost;
  }

  /// Set itinerary directly (e.g., from AI generation)
  void setItinerary(Itinerary itinerary) {
    _currentItinerary = itinerary;
    notifyListeners();
  }

  /// Check if itinerary has any activities
  bool get hasActivities {
    if (_currentItinerary == null) return false;
    return _currentItinerary!.days.any((day) => day.activities.isNotEmpty);
  }

  /// Clear current itinerary
  void clear() {
    _currentItinerary = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
