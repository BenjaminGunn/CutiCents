import '../expense.dart';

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

class SplitValidator {
  /// Calculate how much each participant owes for an equal split expense
  static List<ExpenseShare> calculateEqualSplit(Expense expense) {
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
  static String? validateUnequalSplit({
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
  static List<ExpenseShare> calculateExpenseShares(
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
}
