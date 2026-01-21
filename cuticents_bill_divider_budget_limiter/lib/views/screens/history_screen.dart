import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/expense.dart';
import '../../models/category.dart';
import '../../viewmodels/expense_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/expense_item.dart';

class HistoryScreen extends StatefulWidget {
  final String tripId;

  const HistoryScreen({super.key, required this.tripId});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _currentNavIndex = 1;
  ExpenseCategory? _selectedCategory;

  List<Expense> _getFilteredExpenses(ExpenseViewModel expenseViewModel) {
    return expenseViewModel.getExpensesByCategory(_selectedCategory);
  }

  Map<String, List<Expense>> _groupExpenses(List<Expense> expenses) {
    final grouped = <String, List<Expense>>{};
    for (final expense in expenses) {
      final dateKey = _getDateLabel(expense.dateTime);
      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(expense);
    }
    return grouped;
  }

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expenseDate = DateTime(date.year, date.month, date.day);

    if (expenseDate == today) {
      return 'TODAY';
    } else if (expenseDate == today.subtract(const Duration(days: 1))) {
      return 'YESTERDAY';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseViewModel>(
      builder: (context, expenseViewModel, child) {
        final filteredExpenses = _getFilteredExpenses(expenseViewModel);
        final groupedExpenses = _groupExpenses(filteredExpenses);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('History'),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category Filters
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChip(
                              label: 'All',
                              isSelected: _selectedCategory == null,
                              onTap: () {
                                setState(() {
                                  _selectedCategory = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Food',
                              isSelected: _selectedCategory == ExpenseCategory.food,
                              onTap: () {
                                setState(() {
                                  _selectedCategory = ExpenseCategory.food;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Transport',
                              isSelected: _selectedCategory == ExpenseCategory.transport,
                              onTap: () {
                                setState(() {
                                  _selectedCategory = ExpenseCategory.transport;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Stay',
                              isSelected: _selectedCategory == ExpenseCategory.accommodation,
                              onTap: () {
                                setState(() {
                                  _selectedCategory = ExpenseCategory.accommodation;
                                });
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Spending Summary
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Spent',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                            Text(
                              'RM ${expenseViewModel.totalSpent.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Expense List
                      ...groupedExpenses.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...entry.value.map((expense) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ExpenseItem(
                                  expense: expense,
                                  onTap: () {
                                    // TODO: Navigate to expense details
                                  },
                                ),
                              );
                            }),
                            const SizedBox(height: 12),
                          ],
                        );
                      }),

                      if (filteredExpenses.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.only(top: 40),
                            child: Text(
                              'No expenses found',
                              style: TextStyle(
                                fontSize: 16,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              BottomNavBar(
                currentIndex: _currentNavIndex,
                onTap: (index) {
                  setState(() {
                    _currentNavIndex = index;
                  });
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : AppTheme.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? AppTheme.white : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}
