import '../trip.dart';

class BudgetValidator {
  /// Validate if adding an expense would exceed the budget
  static bool isOverBudget(Trip? trip, double totalSpent) {
    if (trip == null) return false;
    return totalSpent > trip.totalBudget;
  }

  /// Check if a new expense would exceed the budget
  static bool wouldExceedBudget(Trip? trip, double totalSpent, double newExpenseAmount) {
    if (trip == null) return false;
    return (totalSpent + newExpenseAmount) > trip.totalBudget;
  }

  /// Get budget warning message if applicable
  static String? getBudgetWarning(Trip? trip, double totalSpent, double newExpenseAmount) {
    if (trip == null) return null;

    final newTotal = totalSpent + newExpenseAmount;
    final budget = trip.totalBudget;

    if (newTotal > budget) {
      final overBy = newTotal - budget;
      return 'Warning: This expense will exceed your budget by RM ${overBy.toStringAsFixed(2)}';
    }

    // Prevent division by zero
    if (budget <= 0) return null;

    final percentUsed = (newTotal / budget) * 100;
    if (percentUsed > 90) {
      return 'Warning: You will have used ${percentUsed.toStringAsFixed(0)}% of your budget';
    }

    return null;
  }
}
