import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../models/category.dart';
import '../../viewmodels/trip_viewmodel.dart';
import '../../viewmodels/expense_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/category_input.dart';

class TripBudgetScreen extends StatefulWidget {
  final Trip trip;

  const TripBudgetScreen({super.key, required this.trip});

  @override
  State<TripBudgetScreen> createState() => _TripBudgetScreenState();
}

class _TripBudgetScreenState extends State<TripBudgetScreen> {
  late TextEditingController _budgetController;
  late Map<ExpenseCategory, double> _categoryLimits;
  int _currentNavIndex = 1;

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController(
      text: widget.trip.totalBudget.toStringAsFixed(0),
    );
    _categoryLimits = {
      for (var cb in widget.trip.categoryBudgets) cb.category: cb.limit,
    };
    // Initialize default categories if empty
    if (_categoryLimits.isEmpty) {
      _categoryLimits = {
        ExpenseCategory.food: 0,
        ExpenseCategory.transport: 0,
        ExpenseCategory.accommodation: 0,
      };
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  double get _totalAllocated {
    return _categoryLimits.values.fold(0, (sum, v) => sum + v);
  }

  double get _totalBudget {
    return double.tryParse(_budgetController.text) ?? 0;
  }

  double get _remainingUnallocated {
    return _totalBudget - _totalAllocated;
  }

  void _addCategory() {
    // Find a category not yet added
    final available = ExpenseCategory.values
        .where((c) => !_categoryLimits.containsKey(c))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All categories already added')),
      );
      return;
    }

    setState(() {
      _categoryLimits[available.first] = 0;
    });
  }

  void _saveConfiguration() async {
    final tripViewModel = context.read<TripViewModel>();
    final expenseViewModel = context.read<ExpenseViewModel>();

    // Create category budgets list
    final categoryBudgets = _categoryLimits.entries
        .map((e) => CategoryBudget(category: e.key, limit: e.value))
        .toList();

    // Update trip
    final error = await tripViewModel.updateBudgetConfiguration(
      tripId: widget.trip.id,
      totalBudget: _totalBudget,
      categoryBudgets: categoryBudgets,
    );

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    // Update expense viewmodel with new trip data
    if (tripViewModel.currentTrip != null) {
      expenseViewModel.setCurrentTrip(tripViewModel.currentTrip!);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuration saved!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Trip Budget'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total Budget Input
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Trip Budget (RM)',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text(
                              'RM ',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _budgetController,
                                keyboardType: TextInputType.number,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Remaining Unallocated Budget
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _remainingUnallocated >= 0
                          ? AppTheme.success.withOpacity(0.1)
                          : AppTheme.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet,
                          size: 18,
                          color: _remainingUnallocated >= 0
                              ? AppTheme.success
                              : AppTheme.error,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Remaining Unallocated Budget',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            Text(
                              'RM ${_remainingUnallocated.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _remainingUnallocated >= 0
                                    ? AppTheme.success
                                    : AppTheme.error,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Category Limits Header
                  const Text(
                    'CATEGORY LIMITS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Category Inputs
                  ..._categoryLimits.entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: CategoryInput(
                        category: entry.key,
                        value: entry.value,
                        onChanged: (value) {
                          setState(() {
                            _categoryLimits[entry.key] = value;
                          });
                        },
                      ),
                    );
                  }),

                  const SizedBox(height: 8),

                  // Add Category Button
                  TextButton.icon(
                    onPressed: _addCategory,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add New Category'),
                  ),

                  const SizedBox(height: 24),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveConfiguration,
                      child: const Text('Save Configuration'),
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
  }
}
