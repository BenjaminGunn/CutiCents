import '../models/trip.dart';
import '../models/expense.dart';
import '../models/user.dart';

/// Mock Firebase Service - Replace with real Firebase when configured
/// This allows the app to run without Firebase setup
class FirebaseService {
  // In-memory storage for mock data
  final Map<String, Trip> _trips = {};
  final Map<String, User> _users = {};
  final Map<String, List<Expense>> _expenses = {};
  final Map<String, Map<String, bool>> _paidSettlements = {};

  FirebaseService();

  // ============================================================
  // TRIP OPERATIONS
  // ============================================================

  Future<void> createTrip(Trip trip) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _trips[trip.id] = trip;
  }

  Future<Trip?> getTrip(String tripId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _trips[tripId];
  }

  Future<Trip?> getTripByInviteCode(String inviteCode) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _trips.values.firstWhere((t) => t.inviteCode == inviteCode);
    } catch (_) {
      return null;
    }
  }

  Future<List<Trip>> getUserTrips(String userId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _trips.values
        .where((t) => t.memberIds.contains(userId))
        .toList();
  }

  Future<void> updateTrip(Trip trip) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _trips[trip.id] = trip;
  }

  Future<void> deleteTrip(String tripId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _trips.remove(tripId);
    _expenses.remove(tripId);
  }

  // ============================================================
  // EXPENSE OPERATIONS
  // ============================================================

  Future<void> createExpense(String tripId, Expense expense) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _expenses.putIfAbsent(tripId, () => []);
    _expenses[tripId]!.add(expense);

    // Update trip's totalSpent and lock roster
    final trip = _trips[tripId];
    if (trip != null) {
      final totalSpent = _expenses[tripId]!.fold<double>(0, (sum, e) => sum + e.amount);
      _trips[tripId] = trip.copyWith(
        totalSpent: totalSpent,
        isRosterLocked: true,
      );
    }
  }

  Future<List<Expense>> getTripExpenses(String tripId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _expenses[tripId] ?? [];
  }

  Future<void> updateExpense(String tripId, Expense expense) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final expenses = _expenses[tripId];
    if (expenses != null) {
      final index = expenses.indexWhere((e) => e.id == expense.id);
      if (index >= 0) {
        expenses[index] = expense;
      }
    }

    // Recalculate total spent
    final trip = _trips[tripId];
    if (trip != null && _expenses[tripId] != null) {
      final totalSpent = _expenses[tripId]!.fold<double>(0, (sum, e) => sum + e.amount);
      _trips[tripId] = trip.copyWith(totalSpent: totalSpent);
    }
  }

  Future<void> deleteExpense(String tripId, String expenseId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _expenses[tripId]?.removeWhere((e) => e.id == expenseId);

    // Recalculate total spent
    final trip = _trips[tripId];
    if (trip != null) {
      final totalSpent = _expenses[tripId]?.fold<double>(0, (sum, e) => sum + e.amount) ?? 0;
      _trips[tripId] = trip.copyWith(totalSpent: totalSpent);
    }
  }

  // ============================================================
  // USER OPERATIONS
  // ============================================================

  Future<void> createUser(User user) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _users[user.id] = user;
  }

  Future<User?> getUser(String userId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _users[userId];
  }

  Future<List<User>> getUsers(List<String> userIds) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return userIds
        .map((id) => _users[id])
        .whereType<User>()
        .toList();
  }

  Future<void> updateUser(User user) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _users[user.id] = user;
  }

  Future<User?> getUserByEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _users.values.firstWhere((u) => u.email == email);
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // SETTLEMENT OPERATIONS
  // ============================================================

  Future<void> markSettlementPaid({
    required String tripId,
    required String fromUserId,
    required String toUserId,
    required double amount,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final settlementId = '${fromUserId}_$toUserId';
    _paidSettlements.putIfAbsent(tripId, () => {});
    _paidSettlements[tripId]![settlementId] = true;
  }

  Future<Map<String, bool>> getPaidSettlements(String tripId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _paidSettlements[tripId] ?? {};
  }
}
