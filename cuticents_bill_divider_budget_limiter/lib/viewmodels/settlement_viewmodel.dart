import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../services/firebase_service.dart';

/// Represents a debt settlement between two users
class Settlement {
  final String fromUserId;
  final String fromUserName;
  final String toUserId;
  final String toUserName;
  final double amount;
  bool isPaid;

  Settlement({
    required this.fromUserId,
    required this.fromUserName,
    required this.toUserId,
    required this.toUserName,
    required this.amount,
    this.isPaid = false,
  });

  String get id => '${fromUserId}_$toUserId';
}

class SettlementViewModel extends ChangeNotifier {
  final FirebaseService _firebaseService;

  List<Settlement> _settlements = [];
  Map<String, bool> _paidSettlements = {};
  bool _isLoading = false;
  String? _errorMessage;
  String? _currentTripId;

  SettlementViewModel({FirebaseService? firebaseService})
      : _firebaseService = firebaseService ?? FirebaseService();

  // Getters
  List<Settlement> get settlements => _settlements;
  List<Settlement> get unpaidSettlements =>
      _settlements.where((s) => !s.isPaid).toList();
  List<Settlement> get paidSettlements =>
      _settlements.where((s) => s.isPaid).toList();
  int get transactionsNeeded => unpaidSettlements.length;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Calculate settlements from expenses
  void calculateSettlements({
    required List<Expense> expenses,
    required Map<String, String> userNames,
    required String tripId,
  }) {
    _currentTripId = tripId;

    if (expenses.isEmpty) {
      _settlements = [];
      notifyListeners();
      return;
    }

    // Track net balance for each user
    // Positive = they are owed money, Negative = they owe money
    final Map<String, double> balances = {};

    for (final expense in expenses) {
      final payerId = expense.payerId;
      final participantCount = expense.participantIds.length;

      if (participantCount == 0) continue;

      // Calculate share per person (equal split)
      final shareAmount = expense.amount / participantCount;

      // Payer paid the full amount, so they are owed by others
      balances[payerId] = (balances[payerId] ?? 0) + expense.amount;

      // Each participant owes their share
      for (final participantId in expense.participantIds) {
        balances[participantId] = (balances[participantId] ?? 0) - shareAmount;
      }
    }

    // Simplify debts using the "min-cash flow" algorithm
    _settlements = _simplifyDebts(balances, userNames);

    // Apply paid status from cache
    for (final settlement in _settlements) {
      if (_paidSettlements[settlement.id] == true) {
        settlement.isPaid = true;
      }
    }

    notifyListeners();
  }

  /// Load paid settlement status from Firestore
  Future<void> loadPaidSettlements(String tripId) async {
    try {
      _paidSettlements = await _firebaseService.getPaidSettlements(tripId);

      // Update settlement isPaid status
      for (final settlement in _settlements) {
        if (_paidSettlements[settlement.id] == true) {
          settlement.isPaid = true;
        }
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load settlement status: $e';
      notifyListeners();
    }
  }

  /// Simplify debts to minimize number of transactions
  List<Settlement> _simplifyDebts(
    Map<String, double> balances,
    Map<String, String> userNames,
  ) {
    final settlements = <Settlement>[];

    // Separate creditors (positive balance) and debtors (negative balance)
    final creditors = <MapEntry<String, double>>[];
    final debtors = <MapEntry<String, double>>[];

    for (final entry in balances.entries) {
      // Round to avoid floating point issues
      final roundedBalance = double.parse(entry.value.toStringAsFixed(2));
      if (roundedBalance > 0.01) {
        creditors.add(MapEntry(entry.key, roundedBalance));
      } else if (roundedBalance < -0.01) {
        debtors.add(MapEntry(entry.key, roundedBalance.abs()));
      }
    }

    // Sort by amount (largest first) for more efficient settlement
    creditors.sort((a, b) => b.value.compareTo(a.value));
    debtors.sort((a, b) => b.value.compareTo(a.value));

    // Match debtors to creditors
    int i = 0, j = 0;
    final creditorBalances = creditors.map((e) => e.value).toList();
    final debtorBalances = debtors.map((e) => e.value).toList();

    while (i < creditors.length && j < debtors.length) {
      final creditorId = creditors[i].key;
      final debtorId = debtors[j].key;

      final amount = creditorBalances[i] < debtorBalances[j]
          ? creditorBalances[i]
          : debtorBalances[j];

      if (amount > 0.01) {
        settlements.add(Settlement(
          fromUserId: debtorId,
          fromUserName: userNames[debtorId] ?? 'Unknown',
          toUserId: creditorId,
          toUserName: userNames[creditorId] ?? 'Unknown',
          amount: double.parse(amount.toStringAsFixed(2)),
        ));
      }

      creditorBalances[i] -= amount;
      debtorBalances[j] -= amount;

      if (creditorBalances[i] < 0.01) i++;
      if (debtorBalances[j] < 0.01) j++;
    }

    return settlements;
  }

  /// Mark a settlement as paid
  Future<String?> markAsPaid(Settlement settlement) async {
    if (_currentTripId == null) {
      return 'No trip selected';
    }

    _isLoading = true;
    notifyListeners();

    try {
      await _firebaseService.markSettlementPaid(
        tripId: _currentTripId!,
        fromUserId: settlement.fromUserId,
        toUserId: settlement.toUserId,
        amount: settlement.amount,
      );

      settlement.isPaid = true;
      _paidSettlements[settlement.id] = true;

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to mark as paid: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Get settlement summary for a specific user
  Map<String, double> getUserSettlementSummary(String userId) {
    double totalOwed = 0; // Money others owe this user
    double totalOwing = 0; // Money this user owes others

    for (final settlement in _settlements) {
      if (settlement.isPaid) continue;

      if (settlement.toUserId == userId) {
        totalOwed += settlement.amount;
      } else if (settlement.fromUserId == userId) {
        totalOwing += settlement.amount;
      }
    }

    return {
      'owed': totalOwed,
      'owing': totalOwing,
      'net': totalOwed - totalOwing,
    };
  }

  /// Clear all data
  void clear() {
    _settlements = [];
    _paidSettlements = {};
    _currentTripId = null;
    _errorMessage = null;
    notifyListeners();
  }
}
