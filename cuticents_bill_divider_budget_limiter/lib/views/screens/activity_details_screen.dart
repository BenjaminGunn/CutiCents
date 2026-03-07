import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity.dart';
import '../../viewmodels/itinerary_viewmodel.dart';
import '../../theme/app_theme.dart';

class ActivityDetailsScreen extends StatefulWidget {
  final Activity activity;
  final String dayId;

  const ActivityDetailsScreen({
    super.key,
    required this.activity,
    required this.dayId,
  });

  @override
  State<ActivityDetailsScreen> createState() => _ActivityDetailsScreenState();
}

class _ActivityDetailsScreenState extends State<ActivityDetailsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _locationController;
  late TextEditingController _costController;
  late TextEditingController _descriptionController;
  late TextEditingController _notesController;
  TimeOfDay? _selectedTime;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.activity.name);
    _locationController = TextEditingController(text: widget.activity.location);
    _costController = TextEditingController(text: widget.activity.cost.toStringAsFixed(2));
    _descriptionController = TextEditingController(text: widget.activity.description ?? '');
    _notesController = TextEditingController(text: widget.activity.personalNotes ?? '');
    if (widget.activity.time != null) {
      _selectedTime = TimeOfDay.fromDateTime(widget.activity.time!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _costController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryBlue,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _saveChanges() {
    final itineraryViewModel = context.read<ItineraryViewModel>();

    DateTime? newTime;
    if (_selectedTime != null) {
      final now = DateTime.now();
      newTime = DateTime(now.year, now.month, now.day, _selectedTime!.hour, _selectedTime!.minute);
    }

    final updatedActivity = widget.activity.copyWith(
      name: _nameController.text,
      location: _locationController.text,
      cost: double.tryParse(_costController.text) ?? 0,
      description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
      personalNotes: _notesController.text.isEmpty ? null : _notesController.text,
      time: newTime,
    );

    itineraryViewModel.updateActivity(widget.dayId, updatedActivity);
    setState(() {
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity updated')),
    );
  }

  void _removeActivity() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Activity'),
        content: const Text('Are you sure you want to remove this activity?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final itineraryViewModel = context.read<ItineraryViewModel>();
              itineraryViewModel.removeActivity(widget.dayId, widget.activity.id);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close details screen
            },
            child: const Text('Remove', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        title: const Text('Activity Details'),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () {
              setState(() {
                _isEditing = !_isEditing;
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Activity Name
            _buildLabel('Activity Name'),
            const SizedBox(height: 8),
            _isEditing
                ? TextField(
                    controller: _nameController,
                    decoration: _inputDecoration(),
                  )
                : Text(
                    widget.activity.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
            const SizedBox(height: 20),

            // Time
            _buildLabel('Time'),
            const SizedBox(height: 8),
            _isEditing
                ? GestureDetector(
                    onTap: _selectTime,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.divider),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time, color: AppTheme.textSecondary),
                          const SizedBox(width: 12),
                          Text(
                            _selectedTime?.format(context) ?? 'Select time',
                            style: TextStyle(
                              fontSize: 16,
                              color: _selectedTime != null ? AppTheme.textPrimary : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Text(
                    widget.activity.timeString.isNotEmpty ? widget.activity.timeString : 'No time set',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
            const SizedBox(height: 20),

            // Location
            _buildLabel('Location'),
            const SizedBox(height: 8),
            _isEditing
                ? TextField(
                    controller: _locationController,
                    decoration: _inputDecoration(),
                  )
                : Text(
                    widget.activity.location.isNotEmpty ? widget.activity.location : 'No location set',
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
            const SizedBox(height: 20),

            // Cost
            _buildLabel('Cost (RM)'),
            const SizedBox(height: 8),
            _isEditing
                ? TextField(
                    controller: _costController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration(),
                  )
                : Text(
                    'RM ${widget.activity.cost.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.success,
                    ),
                  ),
            const SizedBox(height: 20),

            // Description
            _buildLabel('Description'),
            const SizedBox(height: 8),
            _isEditing
                ? TextField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: _inputDecoration(hint: 'Add a description...'),
                  )
                : Text(
                    widget.activity.description ?? 'No description',
                    style: TextStyle(
                      fontSize: 14,
                      color: widget.activity.description != null
                          ? AppTheme.textPrimary
                          : AppTheme.textMuted,
                      fontStyle: widget.activity.description == null ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
            const SizedBox(height: 20),

            // Personal Notes
            _buildLabel('Personal Notes'),
            const SizedBox(height: 8),
            _isEditing
                ? TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: _inputDecoration(hint: 'Add personal notes...'),
                  )
                : Text(
                    widget.activity.personalNotes ?? 'No notes',
                    style: TextStyle(
                      fontSize: 14,
                      color: widget.activity.personalNotes != null
                          ? AppTheme.textPrimary
                          : AppTheme.textMuted,
                      fontStyle: widget.activity.personalNotes == null ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
            const SizedBox(height: 32),

            // Action buttons
            if (_isEditing) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Save Changes',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Remove activity button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _removeActivity,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Remove Activity',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppTheme.textSecondary,
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppTheme.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.divider),
      ),
    );
  }
}
