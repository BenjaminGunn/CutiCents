import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/trip.dart';
import '../models/category.dart';

/// Represents how much each participant owes for an expense
class ExpenseShare {
  final String odorId;
  final String userId;
  final String userName;
  final double amount;

  ExpenseShare({
    required this.odorId,
    required this.userId,
    required this.userName,
    required this.amount,
  });
}

/// Represents a debt settlement between two users
class DebtSettlement {
  final String fromUserId;
  final String fromUserName;
  final String toUserId;
  final String toUserName;
  final double amount;
  bool isPaid;

  DebtSettlement({
    required this.fromUserId,
    required this.fromUserName,
    required this.toUserId,
    required this.toUserName,
    required this.amount,
    this.isPaid = false,
  });
}

class ExpenseViewModel extends ChangeNotifier {
  List<Expense> _expenses = [];
  Trip? _currentTrip;
  bool _isLoading = false;
  String? _errorMessage;

  // Budget validation flag
  bool _isOverBudget = false;

  // Getters
  List<Expense> get expenses => _expenses;
  Trip? get currentTrip => _currentTrip;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isOverBudget => _isOverBudget;

  /// Total amount spent across all expenses
  double get totalSpent {
    return _expenses.fold(0, (sum, expense) => sum + expense.amount);
  }

  /// Remaining budget
  double get remainingBudget {
    if (_currentTrip == null) return 0;
    return _currentTrip!.totalBudget - totalSpent;
  }

  /// Budget usage percentage
  double get budgetPercentUsed {
    if (_currentTrip == null || _currentTrip!.totalBudget == 0) return 0;
    return (totalSpent / _currentTrip!.totalBudget) * 100;
  }

  /// Set the current trip context
  void setCurrentTrip(Trip trip) {
    _currentTrip = trip;
    _validateBudget();
    notifyListeners();
  }

  /// Load expenses for a trip
  void loadExpenses(List<Expense> expenses) {
    _expenses = expenses;
    _validateBudget();
    notifyListeners();
  }

  // ============================================================
  // 1. ROSTER LOCK LOGIC
  // ============================================================

  /// Check if new members can be added to the trip
  bool canAddMembers() {
    if (_currentTrip == null) return false;
    return !_currentTrip!.isRosterLocked;
  }

  /// Attempt to add a new member to the trip
  /// Returns error message if not allowed, null if successful
  String? addMemberToTrip(String memberId) {
    if (_currentTrip == null) {
      return 'No trip selected';
    }

    // Check if roster is locked
    if (_currentTrip!.isRosterLocked) {
      return 'Cannot add members after expenses have been logged. The roster is locked.';
    }

    // Check if member already exists
    if (_currentTrip!.memberIds.contains(memberId)) {
      return 'Member is already part of this trip';
    }

    // Add member
    final updatedMemberIds = [..._currentTrip!.memberIds, memberId];
    _currentTrip = _currentTrip!.copyWith(memberIds: updatedMemberIds);
    notifyListeners();

    return null; // Success
  }

  /// Remove a member from the trip (only if roster is not locked)
  String? removeMemberFromTrip(String memberId) {
    if (_currentTrip == null) {
      return 'No trip selected';
    }

    if (_currentTrip!.isRosterLocked) {
      return 'Cannot remove members after expenses have been logged. The roster is locked.';
    }

    final updatedMemberIds = _currentTrip!.memberIds
        .where((id) => id != memberId)
        .toList();
    _currentTrip = _currentTrip!.copyWith(memberIds: updatedMemberIds);
    notifyListeners();

    return null;
  }

  /// Lock the roster (called automatically when first expense is added)
  void _lockRoster() {
    if (_currentTrip != null && !_currentTrip!.isRosterLocked) {
      _currentTrip = _currentTrip!.copyWith(isRosterLocked: true);
      notifyListeners();
    }
  }

  // ============================================================
  // 2. SPLIT LOGIC
  // ============================================================

  /// Calculate how much each participant owes for an equal split expense
  List<ExpenseShare> calculateEqualSplit(Expense expense) {
    if (expense.participantIds.isEmpty) {
      return [];
    }

    final shareAmount = expense.amount / expense.participantIds.length;

    return expense.participantIds.map((participantId) {
      return ExpenseShare(
        odorId: expense.id,
        userId: participantId,
        userName: '', // To be filled by caller with actual user names
        amount: shareAmount,
      );
    }).toList();
  }

  /// Validate unequal split amounts add up to total
  /// Returns null if valid, error message if invalid
  String? validateUnequalSplit({
    required double totalAmount,
    required Map<String, double> shares,
  }) {
    if (shares.isEmpty) {
      return 'At least one participant must be assigned a share';
    }

    final totalShares = shares.values.fold(0.0, (sum, amount) => sum + amount);

    // Allow for small floating point differences (within 1 cent)
    if ((totalShares - totalAmount).abs() > 0.01) {
      return 'Split amounts (${totalShares.toStringAsFixed(2)}) must equal the total amount (${totalAmount.toStringAsFixed(2)})';
    }

    // Check for negative amounts
    for (final entry in shares.entries) {
      if (entry.value < 0) {
        return 'Share amounts cannot be negative';
      }
    }

    return null; // Valid
  }

  /// Calculate expense shares based on split method
  List<ExpenseShare> calculateExpenseShares(
    Expense expense, {
    Map<String, double>? unequalShares,
  }) {
    if (expense.splitMethod == SplitMethod.equal) {
      return calculateEqualSplit(expense);
    } else {
      // Unequal split - use provided shares
      if (unequalShares == null || unequalShares.isEmpty) {
        return [];
      }

      return unequalShares.entries.map((entry) {
        return ExpenseShare(
          odorId: expense.id,
          userId: entry.key,
          userName: '',
          amount: entry.value,
        );
      }).toList();
    }
  }

  /// Calculate all debts for the trip (who owes whom)
  /// This simplifies debts to minimize transactions
  List<DebtSettlement> calculateDebts(Map<String, String> userNames) {
    if (_expenses.isEmpty) {
      return [];
    }

    // Track net balance for each user
    // Positive = they are owed money, Negative = they owe money
    final Map<String, double> balances = {};

    for (final expense in _expenses) {
      final payerId = expense.payerId;

      // Calculate shares for this expense
      final shares = calculateEqualSplit(expense);

      // Payer paid the full amount, so they are owed by others
      balances[payerId] = (balances[payerId] ?? 0) + expense.amount;

      // Each participant owes their share
      for (final share in shares) {
        balances[share.userId] = (balances[share.userId] ?? 0) - share.amount;
      }
    }

    // Simplify debts using the "min-cash flow" algorithm
    return _simplifyDebts(balances, userNames);
  }

  /// Simplify debts to minimize number of transactions
  List<DebtSettlement> _simplifyDebts(
    Map<String, double> balances,
    Map<String, String> userNames,
  ) {
    final settlements = <DebtSettlement>[];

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
        settlements.add(DebtSettlement(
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

  // ============================================================
  // 3. BUDGET VALIDATION
  // ============================================================

  /// Validate if adding an expense would exceed the budget
  void _validateBudget() {
    if (_currentTrip == null) {
      _isOverBudget = false;
      return;
    }
    _isOverBudget = totalSpent > _currentTrip!.totalBudget;
  }

  /// Check if a new expense would exceed the budget
  bool wouldExceedBudget(double newExpenseAmount) {
    if (_currentTrip == null) return false;
    return (totalSpent + newExpenseAmount) > _currentTrip!.totalBudget;
  }

  /// Get budget warning message if applicable
  String? getBudgetWarning(double newExpenseAmount) {
    if (_currentTrip == null) return null;

    final newTotal = totalSpent + newExpenseAmount;
    final budget = _currentTrip!.totalBudget;

    if (newTotal > budget) {
      final overBy = newTotal - budget;
      return 'Warning: This expense will exceed your budget by RM ${overBy.toStringAsFixed(2)}';
    }

    final percentUsed = (newTotal / budget) * 100;
    if (percentUsed > 90) {
      return 'Warning: You will have used ${percentUsed.toStringAsFixed(0)}% of your budget';
    }

    return null;
  }

  // ============================================================
  // EXPENSE CRUD OPERATIONS
  // ============================================================

  /// Add a new expense
  /// Returns error message if failed, null if successful
  String? addExpense(
    Expense expense, {
    Map<String, double>? unequalShares,
  }) {
    if (_currentTrip == null) {
      return 'No trip selected';
    }

    // Validate expense
    if (expense.amount <= 0) {
      return 'Expense amount must be greater than zero';
    }

    if (expense.description.isEmpty) {
      return 'Expense description is required';
    }

    if (expense.participantIds.isEmpty) {
      return 'At least one participant must be selected';
    }

    // Validate participants are trip members
    for (final participantId in expense.participantIds) {
      if (!_currentTrip!.memberIds.contains(participantId)) {
        return 'Participant is not a member of this trip';
      }
    }

    // Validate payer is a trip member
    if (!_currentTrip!.memberIds.contains(expense.payerId)) {
      return 'Payer is not a member of this trip';
    }

    // Validate unequal split if applicable
    if (expense.splitMethod == SplitMethod.unequal) {
      if (unequalShares == null || unequalShares.isEmpty) {
        return 'Unequal split requires share amounts for each participant';
      }

      final validationError = validateUnequalSplit(
        totalAmount: expense.amount,
        shares: unequalShares,
      );
      if (validationError != null) {
        return validationError;
      }
    }

    // Auto-lock roster on first expense
    if (_expenses.isEmpty) {
      _lockRoster();
    }

    // Add expense
    _expenses.add(expense);

    // Update budget validation
    _validateBudget();

    // Update trip's totalSpent
    _currentTrip = _currentTrip!.copyWith(totalSpent: totalSpent);

    notifyListeners();
    return null; // Success
  }

  /// Update an existing expense
  String? updateExpense(
    String expenseId,
    Expense updatedExpense, {
    Map<String, double>? unequalShares,
  }) {
    final index = _expenses.indexWhere((e) => e.id == expenseId);
    if (index == -1) {
      return 'Expense not found';
    }

    // Validate the updated expense
    if (updatedExpense.splitMethod == SplitMethod.unequal && unequalShares != null) {
      final validationError = validateUnequalSplit(
        totalAmount: updatedExpense.amount,
        shares: unequalShares,
      );
      if (validationError != null) {
        return validationError;
      }
    }

    _expenses[index] = updatedExpense;
    _validateBudget();
    _currentTrip = _currentTrip!.copyWith(totalSpent: totalSpent);
    notifyListeners();

    return null;
  }

  /// Delete an expense
  void deleteExpense(String expenseId) {
    _expenses.removeWhere((e) => e.id == expenseId);
    _validateBudget();
    if (_currentTrip != null) {
      _currentTrip = _currentTrip!.copyWith(totalSpent: totalSpent);
    }
    notifyListeners();
  }

  /// Get expenses filtered by category
  List<Expense> getExpensesByCategory(ExpenseCategory? category) {
    if (category == null) {
      return _expenses;
    }
    return _expenses.where((e) => e.category == category).toList();
  }

  /// Get total spent by category
  Map<ExpenseCategory, double> getSpendingByCategory() {
    final spending = <ExpenseCategory, double>{};
    for (final expense in _expenses) {
      spending[expense.category] =
          (spending[expense.category] ?? 0) + expense.amount;
    }
    return spending;
  }

  /// Clear all data
  void clear() {
    _expenses = [];
    _currentTrip = null;
    _isOverBudget = false;
    _errorMessage = null;
    notifyListeners();
  }
}
