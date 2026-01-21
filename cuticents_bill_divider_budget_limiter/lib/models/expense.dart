import 'category.dart';

enum SplitMethod { equal, unequal }

class Expense {
  final String id;
  final String tripId;
  final double amount;
  final String description;
  final String payerId;
  final String payerName;
  final DateTime dateTime;
  final SplitMethod splitMethod;
  final String? receiptUrl;
  final List<String> participantIds;
  final ExpenseCategory category;

  Expense({
    required this.id,
    required this.tripId,
    required this.amount,
    required this.description,
    required this.payerId,
    this.payerName = '',
    required this.dateTime,
    required this.splitMethod,
    this.receiptUrl,
    required this.participantIds,
    this.category = ExpenseCategory.other,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'amount': amount,
      'description': description,
      'payerId': payerId,
      'payerName': payerName,
      'dateTime': dateTime.toIso8601String(),
      'splitMethod': splitMethod.name,
      'receiptUrl': receiptUrl,
      'participantIds': participantIds,
      'category': category.name,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] ?? '',
      tripId: map['tripId'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      description: map['description'] ?? '',
      payerId: map['payerId'] ?? '',
      payerName: map['payerName'] ?? '',
      dateTime: DateTime.parse(map['dateTime']),
      splitMethod: SplitMethod.values.firstWhere(
        (e) => e.name == map['splitMethod'],
        orElse: () => SplitMethod.equal,
      ),
      receiptUrl: map['receiptUrl'],
      participantIds: List<String>.from(map['participantIds'] ?? []),
      category: ExpenseCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => ExpenseCategory.other,
      ),
    );
  }

  Expense copyWith({
    String? id,
    String? tripId,
    double? amount,
    String? description,
    String? payerId,
    String? payerName,
    DateTime? dateTime,
    SplitMethod? splitMethod,
    String? receiptUrl,
    List<String>? participantIds,
    ExpenseCategory? category,
  }) {
    return Expense(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      payerId: payerId ?? this.payerId,
      payerName: payerName ?? this.payerName,
      dateTime: dateTime ?? this.dateTime,
      splitMethod: splitMethod ?? this.splitMethod,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      participantIds: participantIds ?? this.participantIds,
      category: category ?? this.category,
    );
  }
}
