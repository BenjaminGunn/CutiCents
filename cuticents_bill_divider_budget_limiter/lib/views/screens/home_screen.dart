import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../models/expense.dart';
import '../../models/category.dart';
import '../../viewmodels/expense_viewmodel.dart';
import '../../viewmodels/trip_viewmodel.dart';
import '../../viewmodels/user_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/trip_card.dart';
import '../../widgets/quick_action_tile.dart';
import 'trip_budget_screen.dart';
import 'history_screen.dart';
import 'settlement_screen.dart';
import 'group_members_screen.dart';
import 'add_expense_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentNavIndex = 1;

  @override
  void initState() {
    super.initState();
    // Defer initialization until after the first frame to avoid
    // calling notifyListeners() during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  void _initializeData() {
    if (!mounted) return;

    // Initialize with mock trip data for demonstration
    final tripViewModel = context.read<TripViewModel>();
    final expenseViewModel = context.read<ExpenseViewModel>();
    final userViewModel = context.read<UserViewModel>();

    // Create mock trip
    final mockTrip = Trip(
      id: '1',
      name: 'Langkawi 2024',
      location: 'Malaysia',
      totalBudget: 5000,
      inviteCode: 'TRIP24',
      memberIds: ['user1', 'user2'],
      status: TripStatus.ongoing,
      totalSpent: 169,
      categoryBudgets: [
        CategoryBudget(category: ExpenseCategory.food, limit: 1500),
        CategoryBudget(category: ExpenseCategory.transport, limit: 1000),
        CategoryBudget(category: ExpenseCategory.accommodation, limit: 1800),
      ],
    );

    tripViewModel.setCurrentTrip(mockTrip);
    expenseViewModel.setCurrentTrip(mockTrip);

    // Load mock expenses
    final mockExpenses = [
      Expense(
        id: '1',
        tripId: '1',
        amount: 145.00,
        description: 'Seafood Dinner',
        payerId: 'user1',
        payerName: userViewModel.getUserName('user1'),
        dateTime: DateTime.now(),
        splitMethod: SplitMethod.equal,
        participantIds: ['user1', 'user2'],
        category: ExpenseCategory.food,
      ),
      Expense(
        id: '2',
        tripId: '1',
        amount: 24.00,
        description: 'Grab to Beach',
        payerId: 'user2',
        payerName: userViewModel.getUserName('user2'),
        dateTime: DateTime.now(),
        splitMethod: SplitMethod.equal,
        participantIds: ['user1', 'user2'],
        category: ExpenseCategory.transport,
      ),
    ];

    expenseViewModel.loadExpenses(mockExpenses);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<TripViewModel, ExpenseViewModel>(
      builder: (context, tripViewModel, expenseViewModel, child) {
        final currentTrip = tripViewModel.currentTrip;

        if (currentTrip == null) {
          return Scaffold(
            backgroundColor: AppTheme.background,
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Create updated trip with current spending
        final tripWithSpending = currentTrip.copyWith(
          totalSpent: expenseViewModel.totalSpent,
        );

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CutiCents',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Trip Card
                        TripCard(trip: tripWithSpending),

                        // Budget Warning
                        if (expenseViewModel.isOverBudget) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.error.withAlpha(25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppTheme.error,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'You have exceeded your budget by RM ${(expenseViewModel.totalSpent - currentTrip.totalBudget).toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: AppTheme.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),

                        // Set Budget Button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TripBudgetScreen(
                                    trip: tripWithSpending,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.tune, size: 20),
                            label: const Text('Set Budget & Categories'),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Quick Actions
                        Row(
                          children: [
                            Expanded(
                              child: QuickActionTile(
                                icon: Icons.history,
                                label: 'History',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => HistoryScreen(
                                        tripId: currentTrip.id,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: QuickActionTile(
                                icon: Icons.balance,
                                label: 'Settlement',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SettlementScreen(
                                        tripId: currentTrip.id,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: SizedBox(
                            width: (MediaQuery.of(context).size.width - 56) / 2,
                            child: QuickActionTile(
                              icon: Icons.group,
                              label: 'Group',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GroupMembersScreen(
                                      trip: tripWithSpending,
                                    ),
                                  ),
                                );
                              },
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
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddExpenseScreen(tripId: currentTrip.id),
                ),
              );
            },
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
