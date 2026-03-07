import '../expense.dart';
import 'split_validator.dart';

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

class DebtCalculator {
  /// Calculate all debts for the trip (who owes whom)
  /// This simplifies debts to minimize transactions
  static List<DebtSettlement> calculateDebts(
      List<Expense> expenses, Map<String, String> userNames) {
    if (expenses.isEmpty) {
      return [];
    }

    // Track net balance for each user
    // Positive = they are owed money, Negative = they owe money
    final Map<String, double> balances = {};

    for (final expense in expenses) {
      final payerId = expense.payerId;

      // Calculate shares for this expense
      // Note: Currently defaulting to equal split as Expense model doesn't persist unequal shares
      final shares = SplitValidator.calculateEqualSplit(expense);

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
  static List<DebtSettlement> _simplifyDebts(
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
}
