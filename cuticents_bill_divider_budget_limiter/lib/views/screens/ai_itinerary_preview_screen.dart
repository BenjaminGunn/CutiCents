import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../models/itinerary.dart';
import '../../models/activity.dart';
import '../../services/dataset_service.dart';
import '../../services/gemini_service.dart';
import '../../viewmodels/itinerary_viewmodel.dart';
import '../../theme/app_theme.dart';

class AIItineraryPreviewScreen extends StatefulWidget {
  final Trip trip;

  const AIItineraryPreviewScreen({super.key, required this.trip});

  @override
  State<AIItineraryPreviewScreen> createState() => _AIItineraryPreviewScreenState();
}

class _AIItineraryPreviewScreenState extends State<AIItineraryPreviewScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  Itinerary? _generatedItinerary;

  @override
  void initState() {
    super.initState();
    _generateItinerary();
  }

  Future<void> _generateItinerary() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final datasetService = DatasetService();
      final geminiService = GeminiService(datasetService);

      final itinerary = await geminiService.generateItinerary(widget.trip);

      if (mounted) {
        setState(() {
          _generatedItinerary = itinerary;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<bool> _onWillPop() async {
    if (_generatedItinerary != null) {
      final shouldExit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard Itinerary?'),
          content: const Text(
            'You may lose the current AI-generated itinerary. Are you sure you want to exit?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      return shouldExit ?? false;
    }
    return true;
  }

  void _saveItinerary() {
    if (_generatedItinerary == null) return;

    final itineraryViewModel = context.read<ItineraryViewModel>();
    itineraryViewModel.setItinerary(_generatedItinerary!);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Itinerary saved successfully!'),
        backgroundColor: AppTheme.success,
      ),
    );

    Navigator.pop(context, true); // Return true to indicate save was successful
  }

  void _updateActivity(int dayIndex, int activityIndex, Activity updatedActivity) {
    if (_generatedItinerary == null) return;

    setState(() {
      final updatedDays = List<ItineraryDay>.from(_generatedItinerary!.days);
      final day = updatedDays[dayIndex];
      final updatedActivities = List<Activity>.from(day.activities);
      updatedActivities[activityIndex] = updatedActivity;
      updatedDays[dayIndex] = day.copyWith(activities: updatedActivities);
      _generatedItinerary = _generatedItinerary!.copyWith(days: updatedDays);
          });
  }

  void _removeActivity(int dayIndex, int activityIndex) {
    if (_generatedItinerary == null) return;

    setState(() {
      final updatedDays = List<ItineraryDay>.from(_generatedItinerary!.days);
      final day = updatedDays[dayIndex];
      final updatedActivities = List<Activity>.from(day.activities);
      updatedActivities.removeAt(activityIndex);
      updatedDays[dayIndex] = day.copyWith(activities: updatedActivities);
      _generatedItinerary = _generatedItinerary!.copyWith(days: updatedDays);
          });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _onWillPop()) {
          if (mounted) Navigator.pop(context, false);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBlue,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () async {
              if (await _onWillPop()) {
                if (mounted) Navigator.pop(context, false);
              }
            },
          ),
          title: const Text(
            'AI Generated Itinerary',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            if (_generatedItinerary != null)
              TextButton(
                onPressed: _saveItinerary,
                child: const Text(
                  'Save',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_generatedItinerary == null) {
      return const Center(
        child: Text('No itinerary generated'),
      );
    }

    return _buildItineraryPreview();
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Generating your itinerary...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This may take a moment',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.error,
            ),
            const SizedBox(height: 16),
            const Text(
              'Failed to generate itinerary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'An unknown error occurred',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _generateItinerary,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItineraryPreview() {
    return Column(
      children: [
        // Info banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          color: AppTheme.primaryBlue.withAlpha(25),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 20, color: AppTheme.primaryBlue),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Review and edit your itinerary, then tap Save to keep it.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Itinerary list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _generatedItinerary!.days.length,
            itemBuilder: (context, dayIndex) {
              final day = _generatedItinerary!.days[dayIndex];
              return _buildDayCard(day, dayIndex);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDayCard(ItineraryDay day, int dayIndex) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Day ${day.dayNumber}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      day.dateString,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  'RM ${day.totalCost.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),

          // Activities
          if (day.activities.isEmpty)
            const Padding(
              padding: EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Text(
                'No activities for this day',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else
            ...day.activities.asMap().entries.map((entry) {
              final activityIndex = entry.key;
              final activity = entry.value;
              return _buildActivityItem(activity, dayIndex, activityIndex);
            }),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Activity activity, int dayIndex, int activityIndex) {
    IconData typeIcon;
    Color typeColor;

    switch (activity.type) {
      case ActivityType.restaurant:
        typeIcon = Icons.restaurant;
        typeColor = Colors.orange;
        break;
      case ActivityType.hotel:
        typeIcon = Icons.hotel;
        typeColor = Colors.purple;
        break;
      case ActivityType.attraction:
        typeIcon = Icons.place;
        typeColor = AppTheme.primaryBlue;
        break;
      default:
        typeIcon = Icons.event;
        typeColor = AppTheme.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.divider, width: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time badge
          if (activity.time != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                activity.timeString,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: typeColor.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(typeIcon, size: 20, color: typeColor),
            ),
          const SizedBox(width: 12),

          // Activity details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (activity.location.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    activity.location,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
                if (activity.description != null && activity.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    activity.description!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // Cost and actions
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'RM ${activity.cost.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryBlue,
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () => _showActivityOptions(dayIndex, activityIndex, activity),
                child: const Icon(
                  Icons.more_vert,
                  size: 20,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showActivityOptions(int dayIndex, int activityIndex, Activity activity) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit, color: AppTheme.primaryBlue),
              title: const Text('Edit Activity'),
              onTap: () {
                Navigator.pop(context);
                _showEditActivityDialog(dayIndex, activityIndex, activity);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: AppTheme.error),
              title: const Text('Remove Activity'),
              onTap: () {
                Navigator.pop(context);
                _removeActivity(dayIndex, activityIndex);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showEditActivityDialog(int dayIndex, int activityIndex, Activity activity) {
    final nameController = TextEditingController(text: activity.name);
    final costController = TextEditingController(text: activity.cost.toStringAsFixed(2));
    final descController = TextEditingController(text: activity.description ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Activity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: costController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Cost (RM)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final updatedActivity = activity.copyWith(
                name: nameController.text,
                cost: double.tryParse(costController.text) ?? activity.cost,
                description: descController.text.isEmpty ? null : descController.text,
              );
              _updateActivity(dayIndex, activityIndex, updatedActivity);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
