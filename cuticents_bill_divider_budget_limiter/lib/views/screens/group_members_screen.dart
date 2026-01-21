import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../models/user.dart';
import '../../viewmodels/expense_viewmodel.dart';
import '../../viewmodels/trip_viewmodel.dart';
import '../../viewmodels/user_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/member_item.dart';

class GroupMembersScreen extends StatefulWidget {
  final Trip trip;

  const GroupMembersScreen({super.key, required this.trip});

  @override
  State<GroupMembersScreen> createState() => _GroupMembersScreenState();
}

class _GroupMembersScreenState extends State<GroupMembersScreen> {
  int _currentNavIndex = 1;

  void _copyInviteCode() {
    Clipboard.setData(ClipboardData(text: widget.trip.inviteCode));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invite code copied!')),
    );
  }

  void _removeMember(User member) async {
    final expenseViewModel = context.read<ExpenseViewModel>();
    final tripViewModel = context.read<TripViewModel>();

    // Check if we can remove members
    if (!expenseViewModel.canAddMembers()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot remove members after expenses have been logged'),
        ),
      );
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Are you sure you want to remove ${member.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Remove member
    final error = await tripViewModel.removeMember(
      tripId: widget.trip.id,
      memberId: member.id,
    );

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.name} removed from trip')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<TripViewModel, UserViewModel, ExpenseViewModel>(
      builder: (context, tripViewModel, userViewModel, expenseViewModel, child) {
        final currentTrip = tripViewModel.currentTrip ?? widget.trip;
        final currentUserId = userViewModel.currentUser?.id;
        final canModifyMembers = expenseViewModel.canAddMembers();

        // Get member User objects
        final members = currentTrip.memberIds.map((id) {
          return userViewModel.getUserById(id) ??
              User(
                id: id,
                name: userViewModel.getUserName(id),
                email: '',
              );
        }).toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('Group Members'),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Trip Code Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'TRIP CODE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white70,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              currentTrip.inviteCode,
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.white,
                                letterSpacing: 4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _copyInviteCode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.white,
                                foregroundColor: AppTheme.primaryBlue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                              ),
                              child: const Text('Copy Link'),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Members Header
                      const Text(
                        'MEMBERS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                          letterSpacing: 1,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Members List
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: members.asMap().entries.map((entry) {
                            final index = entry.key;
                            final member = entry.value;
                            final isCurrentUser = member.id == currentUserId;
                            final isAdmin = index == 0;

                            return Column(
                              children: [
                                MemberItem(
                                  member: member,
                                  isAdmin: isAdmin,
                                  isCurrentUser: isCurrentUser,
                                  onDelete: !canModifyMembers || isCurrentUser
                                      ? null
                                      : () => _removeMember(member),
                                ),
                                if (index < members.length - 1)
                                  const Divider(height: 1),
                              ],
                            );
                          }).toList(),
                        ),
                      ),

                      // Roster Lock Warning
                      if (!canModifyMembers) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.warning.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 18,
                                color: AppTheme.warning,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Roster is locked. Members cannot be added or removed after expenses are logged.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
