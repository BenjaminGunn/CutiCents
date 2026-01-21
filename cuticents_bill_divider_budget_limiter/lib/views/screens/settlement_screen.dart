import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/expense_viewmodel.dart';
import '../../viewmodels/settlement_viewmodel.dart';
import '../../viewmodels/user_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';

class SettlementScreen extends StatefulWidget {
  final String tripId;

  const SettlementScreen({super.key, required this.tripId});

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen> {
  int _currentNavIndex = 1;

  @override
  void initState() {
    super.initState();
    _calculateSettlements();
  }

  void _calculateSettlements() {
    final expenseViewModel = context.read<ExpenseViewModel>();
    final settlementViewModel = context.read<SettlementViewModel>();
    final userViewModel = context.read<UserViewModel>();

    // Get user names for the trip members
    final trip = expenseViewModel.currentTrip;
    if (trip == null) return;

    final userNames = userViewModel.getUserNames(trip.memberIds);

    // Calculate settlements from expenses
    settlementViewModel.calculateSettlements(
      expenses: expenseViewModel.expenses,
      userNames: userNames,
      tripId: widget.tripId,
    );
  }

  void _markAsPaid(Settlement settlement) async {
    final settlementViewModel = context.read<SettlementViewModel>();
    final error = await settlementViewModel.markAsPaid(settlement);

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marked as paid!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettlementViewModel>(
      builder: (context, settlementViewModel, child) {
        final transactionCount = settlementViewModel.transactionsNeeded;

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('Settlement'),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Info Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 18,
                              color: AppTheme.primaryBlue,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Simplified: $transactionCount transaction${transactionCount != 1 ? 's' : ''} needed.',
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Settlement Cards
                      ...settlementViewModel.settlements.map((settlement) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _SettlementCard(
                            settlement: settlement,
                            onMarkAsPaid: () => _markAsPaid(settlement),
                          ),
                        );
                      }),

                      // All Settled
                      if (settlementViewModel.settlements.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.only(top: 40),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 64,
                                  color: AppTheme.success,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'All settled up!',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'No outstanding balances',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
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

class _SettlementCard extends StatelessWidget {
  final Settlement settlement;
  final VoidCallback onMarkAsPaid;

  const _SettlementCard({
    required this.settlement,
    required this.onMarkAsPaid,
  });

  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    final currentUserId = userViewModel.currentUser?.id;

    // Personalize the display text
    String fromName = settlement.fromUserName;
    String toName = settlement.toUserName;

    if (settlement.fromUserId == currentUserId) {
      fromName = 'You';
    }
    if (settlement.toUserId == currentUserId) {
      toName = 'You';
    }

    return Container(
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
          Text(
            '$fromName pays $toName',
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
                child: Text(
                  fromName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.arrow_forward,
                size: 20,
                color: AppTheme.textMuted,
              ),
              const SizedBox(width: 12),
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
                child: Text(
                  toName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'RM ${settlement.amount.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: settlement.isPaid ? null : onMarkAsPaid,
              style: settlement.isPaid
                  ? ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                    )
                  : null,
              child: Text(settlement.isPaid ? 'Paid' : 'Mark as Paid'),
            ),
          ),
        ],
      ),
    );
  }
}
