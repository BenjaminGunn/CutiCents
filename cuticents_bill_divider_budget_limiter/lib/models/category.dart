import 'package:flutter/material.dart';

enum ExpenseCategory {
  food,
  transport,
  accommodation,
  stay,
  other,
}

extension ExpenseCategoryExtension on ExpenseCategory {
  String get displayName {
    switch (this) {
      case ExpenseCategory.food:
        return 'Food';
      case ExpenseCategory.transport:
        return 'Transport';
      case ExpenseCategory.accommodation:
        return 'Accommodation';
      case ExpenseCategory.stay:
        return 'Stay';
      case ExpenseCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.food:
        return Icons.restaurant;
      case ExpenseCategory.transport:
        return Icons.directions_car;
      case ExpenseCategory.accommodation:
        return Icons.hotel;
      case ExpenseCategory.stay:
        return Icons.night_shelter;
      case ExpenseCategory.other:
        return Icons.category;
    }
  }

  Color get color {
    switch (this) {
      case ExpenseCategory.food:
        return const Color(0xFFFFC107);
      case ExpenseCategory.transport:
        return const Color(0xFF2196F3);
      case ExpenseCategory.accommodation:
        return const Color(0xFF9C27B0);
      case ExpenseCategory.stay:
        return const Color(0xFF4CAF50);
      case ExpenseCategory.other:
        return const Color(0xFF607D8B);
    }
  }
}

class CategoryBudget {
  final ExpenseCategory category;
  final double limit;

  CategoryBudget({
    required this.category,
    required this.limit,
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category.name,
      'limit': limit,
    };
  }

  factory CategoryBudget.fromMap(Map<String, dynamic> map) {
    return CategoryBudget(
      category: ExpenseCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => ExpenseCategory.other,
      ),
      limit: (map['limit'] ?? 0).toDouble(),
    );
  }
}
