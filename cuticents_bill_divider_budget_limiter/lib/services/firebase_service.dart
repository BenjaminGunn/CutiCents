import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/trip.dart';
import '../models/expense.dart';
import '../models/user.dart';

/// Firebase Service using Cloud Firestore
class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  CollectionReference<Map<String, dynamic>> get _tripsCollection =>
      _firestore.collection('trips');
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  FirebaseService();

  // ============================================================
  // TRIP OPERATIONS
  // ============================================================

  Future<void> createTrip(Trip trip) async {
    await _tripsCollection.doc(trip.id).set(trip.toMap());
  }

  Future<Trip?> getTrip(String tripId) async {
    final doc = await _tripsCollection.doc(tripId).get();
    if (doc.exists && doc.data() != null) {
      return Trip.fromMap(doc.data()!);
    }
    return null;
  }

  Future<Trip?> getTripByInviteCode(String inviteCode) async {
    final query = await _tripsCollection
        .where('inviteCode', isEqualTo: inviteCode)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) {
      return Trip.fromMap(query.docs.first.data());
    }
    return null;
  }

  Future<List<Trip>> getUserTrips(String userId) async {
    final query = await _tripsCollection
        .where('memberIds', arrayContains: userId)
        .get();
    return query.docs.map((doc) => Trip.fromMap(doc.data())).toList();
  }

  Future<void> updateTrip(Trip trip) async {
    await _tripsCollection.doc(trip.id).update(trip.toMap());
  }

  Future<void> deleteTrip(String tripId) async {
    // Delete all expenses for this trip first
    final expensesQuery = await _tripsCollection
        .doc(tripId)
        .collection('expenses')
        .get();
    for (final doc in expensesQuery.docs) {
      await doc.reference.delete();
    }
    // Delete the trip
    await _tripsCollection.doc(tripId).delete();
  }

  // ============================================================
  // EXPENSE OPERATIONS
  // ============================================================

  Future<void> createExpense(String tripId, Expense expense) async {
    await _tripsCollection
        .doc(tripId)
        .collection('expenses')
        .doc(expense.id)
        .set(expense.toMap());

    // Update trip's totalSpent and lock roster
    final trip = await getTrip(tripId);
    if (trip != null) {
      final expenses = await getTripExpenses(tripId);
      final totalSpent = expenses.fold<double>(0, (sum, e) => sum + e.amount);
      await updateTrip(trip.copyWith(
        totalSpent: totalSpent,
        isRosterLocked: true,
      ));
    }
  }

  Future<List<Expense>> getTripExpenses(String tripId) async {
    final query = await _tripsCollection
        .doc(tripId)
        .collection('expenses')
        .orderBy('date', descending: true)
        .get();
    return query.docs.map((doc) => Expense.fromMap(doc.data())).toList();
  }

  Future<void> updateExpense(String tripId, Expense expense) async {
    await _tripsCollection
        .doc(tripId)
        .collection('expenses')
        .doc(expense.id)
        .update(expense.toMap());

    // Recalculate total spent
    final trip = await getTrip(tripId);
    if (trip != null) {
      final expenses = await getTripExpenses(tripId);
      final totalSpent = expenses.fold<double>(0, (sum, e) => sum + e.amount);
      await updateTrip(trip.copyWith(totalSpent: totalSpent));
    }
  }

  Future<void> deleteExpense(String tripId, String expenseId) async {
    await _tripsCollection
        .doc(tripId)
        .collection('expenses')
        .doc(expenseId)
        .delete();

    // Recalculate total spent
    final trip = await getTrip(tripId);
    if (trip != null) {
      final expenses = await getTripExpenses(tripId);
      final totalSpent = expenses.fold<double>(0, (sum, e) => sum + e.amount);
      await updateTrip(trip.copyWith(totalSpent: totalSpent));
    }
  }

  // ============================================================
  // USER OPERATIONS
  // ============================================================

  Future<void> createUser(User user) async {
    await _usersCollection.doc(user.id).set(user.toMap());
  }

  Future<User?> getUser(String userId) async {
    final doc = await _usersCollection.doc(userId).get();
    if (doc.exists && doc.data() != null) {
      return User.fromMap(doc.data()!);
    }
    return null;
  }

  Future<List<User>> getUsers(List<String> userIds) async {
    if (userIds.isEmpty) return [];

    // Firestore 'whereIn' has a limit of 10 items
    final List<User> users = [];
    for (var i = 0; i < userIds.length; i += 10) {
      final batch = userIds.skip(i).take(10).toList();
      final query = await _usersCollection
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      users.addAll(query.docs.map((doc) => User.fromMap(doc.data())));
    }
    return users;
  }

  Future<void> updateUser(User user) async {
    await _usersCollection.doc(user.id).update(user.toMap());
  }

  Future<User?> getUserByEmail(String email) async {
    final query = await _usersCollection
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) {
      return User.fromMap(query.docs.first.data());
    }
    return null;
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
    final settlementId = '${fromUserId}_$toUserId';
    await _tripsCollection
        .doc(tripId)
        .collection('settlements')
        .doc(settlementId)
        .set({
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'amount': amount,
      'paid': true,
      'paidAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, bool>> getPaidSettlements(String tripId) async {
    final query = await _tripsCollection
        .doc(tripId)
        .collection('settlements')
        .where('paid', isEqualTo: true)
        .get();

    final Map<String, bool> settlements = {};
    for (final doc in query.docs) {
      settlements[doc.id] = true;
    }
    return settlements;
  }
}
