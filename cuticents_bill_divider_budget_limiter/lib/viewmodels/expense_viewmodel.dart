import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/trip.dart';
import '../models/category.dart';
import '../models/logic/debt_calculator.dart';
import '../models/logic/split_validator.dart';
import '../models/logic/budget_validator.dart';

/// ViewModel for managing expenses, debts, and budget for a trip.
/// 
/// Refactored to delegate business logic to the Model layer classes:
/// - DebtCalculator
/// - SplitValidator
/// - BudgetValidator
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
    return SplitValidator.calculateEqualSplit(expense);
  }

  /// Validate unequal split amounts add up to total
  /// Returns null if valid, error message if invalid
  String? validateUnequalSplit({
    required double totalAmount,
    required Map<String, double> shares,
  }) {
    return SplitValidator.validateUnequalSplit(
        totalAmount: totalAmount, shares: shares);
  }

  /// Calculate expense shares based on split method
  List<ExpenseShare> calculateExpenseShares(
    Expense expense, {
    Map<String, double>? unequalShares,
  }) {
    return SplitValidator.calculateExpenseShares(expense,
        unequalShares: unequalShares);
  }

  /// Calculate all debts for the trip (who owes whom)
  /// This simplifies debts to minimize transactions
  List<DebtSettlement> calculateDebts(Map<String, String> userNames) {
    return DebtCalculator.calculateDebts(_expenses, userNames);
  }

  // ============================================================
  // 3. BUDGET VALIDATION
  // ============================================================

  /// Validate if adding an expense would exceed the budget
  void _validateBudget() {
    _isOverBudget = BudgetValidator.isOverBudget(_currentTrip, totalSpent);
  }

  /// Check if a new expense would exceed the budget
  bool wouldExceedBudget(double newExpenseAmount) {
    return BudgetValidator.wouldExceedBudget(
        _currentTrip, totalSpent, newExpenseAmount);
  }

  /// Get budget warning message if applicable
  String? getBudgetWarning(double newExpenseAmount) {
    return BudgetValidator.getBudgetWarning(
        _currentTrip, totalSpent, newExpenseAmount);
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
    if (updatedExpense.splitMethod == SplitMethod.unequal &&
        unequalShares != null) {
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
