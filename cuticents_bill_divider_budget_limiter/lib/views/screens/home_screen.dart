import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
import 'trips_list_screen.dart';
import 'search_locations_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _buildCurrentScreen(),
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
      floatingActionButton: _currentNavIndex == 1 ? _buildFAB() : null,
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentNavIndex) {
      case 0:
        return const TripsListScreen();
      case 1:
        return _buildBudgetScreen();
      case 2:
        return _buildSearchScreen();
      case 3:
        return _buildProfileScreen();
      default:
        return const TripsListScreen();
    }
  }

  Widget _buildSearchScreen() {
    return SearchLocationsScreen(
      days: const [],
      selectedDayId: null,
      onActivityAdded: (activity, dayId) {
        // No-op for standalone browse mode
      },
      showAppBar: false,
    );
  }

  Widget? _buildFAB() {
    return Consumer<TripViewModel>(
      builder: (context, tripViewModel, child) {
        final currentTrip = tripViewModel.currentTrip;
        if (currentTrip == null) return const SizedBox.shrink();
        return FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddExpenseScreen(tripId: currentTrip.id),
              ),
            );
          },
          child: const Icon(Icons.add),
        );
      },
    );
  }

  Widget _buildBudgetScreen() {
    return Consumer2<TripViewModel, ExpenseViewModel>(
      builder: (context, tripViewModel, expenseViewModel, child) {
        final currentTrip = tripViewModel.currentTrip;

        if (currentTrip == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 64,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No trip selected',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select a trip from the Trips tab to manage your budget',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        // Create updated trip with current spending
        final tripWithSpending = currentTrip.copyWith(
          totalSpent: expenseViewModel.totalSpent,
        );

        return SingleChildScrollView(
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
        );
      },
    );
  }

  Widget _buildProfileScreen() {
    return Consumer<UserViewModel>(
      builder: (context, userViewModel, child) {
        final user = userViewModel.currentUser;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profile',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              // Profile Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
                      child: Text(
                        user?.name.substring(0, 1).toUpperCase() ?? 'U',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      user?.name ?? 'User',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Settings options placeholder
              _buildProfileOption(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () {},
              ),
              _buildProfileOption(
                icon: Icons.help_outline,
                label: 'Help & Support',
                onTap: () {},
              ),
              _buildProfileOption(
                icon: Icons.info_outline,
                label: 'About',
                onTap: () {},
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.divider.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.textSecondary),
            const SizedBox(width: 16),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                color: AppTheme.textPrimary,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.chevron_right,
              color: AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
