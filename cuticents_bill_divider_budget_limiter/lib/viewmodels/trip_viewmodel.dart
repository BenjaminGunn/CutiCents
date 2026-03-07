import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/trip.dart';
import '../models/category.dart';
import '../services/firebase_service.dart';

class TripViewModel extends ChangeNotifier {
  final FirebaseService _firebaseService;

  List<Trip> _trips = [];
  Trip? _currentTrip;
  bool _isLoading = false;
  String? _errorMessage;

  TripViewModel({FirebaseService? firebaseService})
      : _firebaseService = firebaseService ?? FirebaseService();

  // Getters
  List<Trip> get trips => _trips;
  Trip? get currentTrip => _currentTrip;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Generate a unique invite code
  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        6,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  /// Public method to generate invite code
  String generateInviteCode() => _generateInviteCode();

  /// Add a trip directly to the list
  void addTrip(Trip trip) {
    _trips.add(trip);
    notifyListeners();
  }

  /// Create a new trip
  Future<String?> createTrip({
    required String name,
    required String location,
    required double totalBudget,
    required String creatorId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final tripId = DateTime.now().millisecondsSinceEpoch.toString();
      final inviteCode = _generateInviteCode();

      final trip = Trip(
        id: tripId,
        name: name,
        location: location,
        totalBudget: totalBudget,
        inviteCode: inviteCode,
        memberIds: [creatorId],
        isRosterLocked: false,
        status: TripStatus.ongoing,
        categoryBudgets: [],
        totalSpent: 0,
      );

      await _firebaseService.createTrip(trip);
      _trips.add(trip);
      _currentTrip = trip;

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to create trip: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Load all trips for a user
  Future<void> loadUserTrips(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _trips = await _firebaseService.getUserTrips(userId);
      // Auto-update trip statuses based on dates
      await updateTripStatusesBasedOnDates();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to load trips: $e';
      notifyListeners();
    }
  }

  /// Update trip statuses based on current date
  /// - Upcoming trips become Ongoing when start date arrives
  /// - Ongoing trips become Completed when end date passes
  Future<void> updateTripStatusesBasedOnDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (int i = 0; i < _trips.length; i++) {
      final trip = _trips[i];
      TripStatus? newStatus;

      if (trip.startDate != null && trip.endDate != null) {
        final startDate = DateTime(trip.startDate!.year, trip.startDate!.month, trip.startDate!.day);
        final endDate = DateTime(trip.endDate!.year, trip.endDate!.month, trip.endDate!.day);

        if (trip.status == TripStatus.upcoming) {
          // Move to ongoing if start date has arrived
          if (today.isAtSameMomentAs(startDate) || today.isAfter(startDate)) {
            if (today.isAfter(endDate)) {
              newStatus = TripStatus.completed;
            } else {
              newStatus = TripStatus.ongoing;
            }
          }
        } else if (trip.status == TripStatus.ongoing) {
          // Move to completed if end date has passed
          if (today.isAfter(endDate)) {
            newStatus = TripStatus.completed;
          }
        }
      }

      if (newStatus != null) {
        final updatedTrip = trip.copyWith(status: newStatus);
        try {
          await _firebaseService.updateTrip(updatedTrip);
          _trips[i] = updatedTrip;
          if (_currentTrip?.id == trip.id) {
            _currentTrip = updatedTrip;
          }
        } catch (e) {
          // Log error but continue with other trips
          debugPrint('Failed to update trip status for ${trip.id}: $e');
        }
      }
    }
  }

  /// Set the current active trip
  void setCurrentTrip(Trip trip) {
    _currentTrip = trip;
    notifyListeners();
  }

  /// Load a specific trip by ID
  Future<void> loadTrip(String tripId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _currentTrip = await _firebaseService.getTrip(tripId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to load trip: $e';
      notifyListeners();
    }
  }

  /// Join a trip using invite code
  Future<String?> joinTripByCode({
    required String inviteCode,
    required String userId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final trip = await _firebaseService.getTripByInviteCode(inviteCode);

      if (trip == null) {
        _isLoading = false;
        _errorMessage = 'Invalid invite code';
        notifyListeners();
        return _errorMessage;
      }

      // Check if roster is locked
      if (trip.isRosterLocked) {
        _isLoading = false;
        _errorMessage = 'Cannot join trip. The roster has been locked after expenses were added.';
        notifyListeners();
        return _errorMessage;
      }

      // Check if user is already a member
      if (trip.memberIds.contains(userId)) {
        _isLoading = false;
        _errorMessage = 'You are already a member of this trip';
        notifyListeners();
        return _errorMessage;
      }

      // Add user to trip
      final updatedTrip = trip.copyWith(
        memberIds: [...trip.memberIds, userId],
      );

      await _firebaseService.updateTrip(updatedTrip);

      // Add to local list if not already there
      final index = _trips.indexWhere((t) => t.id == trip.id);
      if (index >= 0) {
        _trips[index] = updatedTrip;
      } else {
        _trips.add(updatedTrip);
      }
      _currentTrip = updatedTrip;

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to join trip: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Update trip budget configuration
  Future<String?> updateBudgetConfiguration({
    required String tripId,
    required double totalBudget,
    required List<CategoryBudget> categoryBudgets,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Validate category budgets don't exceed total
      final totalAllocated = categoryBudgets.fold<double>(
        0,
        (sum, cb) => sum + cb.limit,
      );

      if (totalAllocated > totalBudget) {
        _isLoading = false;
        _errorMessage = 'Category budgets cannot exceed total budget';
        notifyListeners();
        return _errorMessage;
      }

      final trip = _trips.firstWhere((t) => t.id == tripId);
      final updatedTrip = trip.copyWith(
        totalBudget: totalBudget,
        categoryBudgets: categoryBudgets,
      );

      await _firebaseService.updateTrip(updatedTrip);

      final index = _trips.indexWhere((t) => t.id == tripId);
      _trips[index] = updatedTrip;
      if (_currentTrip?.id == tripId) {
        _currentTrip = updatedTrip;
      }

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to update budget: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Lock the roster for a trip
  Future<void> lockRoster(String tripId) async {
    try {
      final index = _trips.indexWhere((t) => t.id == tripId);
      if (index < 0) return;

      final updatedTrip = _trips[index].copyWith(isRosterLocked: true);
      await _firebaseService.updateTrip(updatedTrip);

      _trips[index] = updatedTrip;
      if (_currentTrip?.id == tripId) {
        _currentTrip = updatedTrip;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to lock roster: $e';
      notifyListeners();
    }
  }

  /// Update trip's total spent
  void updateTotalSpent(String tripId, double totalSpent) {
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index >= 0) {
      _trips[index] = _trips[index].copyWith(totalSpent: totalSpent);
      if (_currentTrip?.id == tripId) {
        _currentTrip = _trips[index];
      }
      notifyListeners();
    }
  }

  /// Remove a member from trip (only if roster is not locked)
  Future<String?> removeMember({
    required String tripId,
    required String memberId,
  }) async {
    try {
      final trip = _trips.firstWhere((t) => t.id == tripId);

      if (trip.isRosterLocked) {
        return 'Cannot remove members after expenses have been logged';
      }

      final updatedMemberIds = trip.memberIds
          .where((id) => id != memberId)
          .toList();

      final updatedTrip = trip.copyWith(memberIds: updatedMemberIds);
      await _firebaseService.updateTrip(updatedTrip);

      final index = _trips.indexWhere((t) => t.id == tripId);
      _trips[index] = updatedTrip;
      if (_currentTrip?.id == tripId) {
        _currentTrip = updatedTrip;
      }
      notifyListeners();
      return null;
    } catch (e) {
      return 'Failed to remove member: $e';
    }
  }

  /// Complete a trip
  Future<void> completeTrip(String tripId) async {
    try {
      final index = _trips.indexWhere((t) => t.id == tripId);
      if (index < 0) return;

      final updatedTrip = _trips[index].copyWith(status: TripStatus.completed);
      await _firebaseService.updateTrip(updatedTrip);

      _trips[index] = updatedTrip;
      if (_currentTrip?.id == tripId) {
        _currentTrip = updatedTrip;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to complete trip: $e';
      notifyListeners();
    }
  }

  /// Delete a trip
  Future<String?> deleteTrip(String tripId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firebaseService.deleteTrip(tripId);

      _trips.removeWhere((t) => t.id == tripId);
      if (_currentTrip?.id == tripId) {
        _currentTrip = null;
      }

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to delete trip: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
