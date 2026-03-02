import 'package:flutter/material.dart';
import 'package:myapp/models/event.dart';

class EventCreateScreen extends StatefulWidget {
  final DateTime? initialDate;
  final Event? initialEvent;

  const EventCreateScreen({
    Key? key,
    this.initialDate,
    this.initialEvent,
  }) : super(key: key);

  @override
  State<EventCreateScreen> createState() => _EventCreateScreenState();
}

class _EventCreateScreenState extends State<EventCreateScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;
  
  late DateTime _startTime;
  late DateTime _endTime;
  late EventCategory _selectedCategory;
  late EventType _selectedType;
  late EventStatus _selectedStatus;
  late EffortLevel _selectedEffortLevel;
  
  bool _isRecurring = false;

  @override
  void initState() {
    super.initState();
    
    if (widget.initialEvent != null) {
      // Edit mode
      final event = widget.initialEvent!;
      _titleController = TextEditingController(text: event.title);
      _descriptionController = TextEditingController(text: event.description);
      _locationController = TextEditingController(text: event.location);
      _startTime = event.startTime;
      _endTime = event.endTime;
      _selectedCategory = event.category;
      _selectedType = event.type;
      _selectedStatus = event.status;
      _selectedEffortLevel = event.effortLevel;
      _isRecurring = event.isRecurring ?? false;
    } else {
      // Create mode
      final baseDate = widget.initialDate ?? DateTime.now();
      _titleController = TextEditingController();
      _descriptionController = TextEditingController();
      _locationController = TextEditingController();
      _startTime = DateTime(
        baseDate.year,
        baseDate.month,
        baseDate.day,
        9,
        0,
      );
      _endTime = _startTime.add(const Duration(hours: 1));
      _selectedCategory = EventCategory.personal;
      _selectedType = EventType.flexible;
      _selectedStatus = EventStatus.pending;
      _selectedEffortLevel = EffortLevel.medium;
      _isRecurring = false;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectStartTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_startTime),
      );

      if (time != null) {
        setState(() {
          _startTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
          // Ensure end time is after start time
          if (_endTime.isBefore(_startTime)) {
            _endTime = _startTime.add(const Duration(hours: 1));
          }
        });
      }
    }
  }

  Future<void> _selectEndTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _endTime,
      firstDate: _startTime,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_endTime),
      );

      if (time != null) {
        setState(() {
          _endTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
          // Ensure end time is after start time
          if (_endTime.isBefore(_startTime)) {
            _endTime = _startTime.add(const Duration(hours: 1));
          }
        });
      }
    }
  }

  void _saveEvent() {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title is required')),
      );
      return;
    }

    final event = Event(
      id: widget.initialEvent?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '', // Will be set by provider
      title: _titleController.text,
      description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
      category: _selectedCategory,
      type: _selectedType,
      startTime: _startTime,
      endTime: _endTime,
      location: _locationController.text.isEmpty ? null : _locationController.text,
      effortLevel: _selectedEffortLevel,
      status: _selectedStatus,
      isRecurring: _isRecurring,
      createdAt: widget.initialEvent?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    Navigator.of(context).pop(event);
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.initialEvent != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Event' : 'New Event'),
        actions: [
          if (isEditMode)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                // Delete will be handled by parent
                Navigator.pop(context);
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Event Title',
                hintText: 'What is this event?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Description
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add details about this event',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Location
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location',
                hintText: 'Where is this event?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Start Time
            ListTile(
              title: const Text('Start Time'),
              subtitle: Text(_formatDateTime(_startTime)),
              trailing: const Icon(Icons.access_time),
              onTap: _selectStartTime,
              tileColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 12),

            // End Time
            ListTile(
              title: const Text('End Time'),
              subtitle: Text(_formatDateTime(_endTime)),
              trailing: const Icon(Icons.access_time),
              onTap: _selectEndTime,
              tileColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 16),

            // Duration display
            Text(
              'Duration: ${_calculateDuration()}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // Category
            Text(
              'Category',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: EventCategory.values.map((category) {
                  final isSelected = _selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(category.toString().split('.').last),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Type
            Text(
              'Type',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: EventType.values.map((type) {
                final isSelected = _selectedType == type;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(type.toString().split('.').last),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedType = type;
                        });
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Status
            Text(
              'Status',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: EventStatus.values.map((status) {
                final isSelected = _selectedStatus == status;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(status.toString().split('.').last),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedStatus = status;
                        });
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Effort Level
            Text(
              'Effort Level',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: EffortLevel.values.map((level) {
                final isSelected = _selectedEffortLevel == level;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(level.toString().split('.').last),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedEffortLevel = level;
                        });
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Recurring
            CheckboxListTile(
              title: const Text('Recurring event'),
              value: _isRecurring,
              onChanged: (value) {
                setState(() {
                  _isRecurring = value ?? false;
                });
              },
            ),
            const SizedBox(height: 24),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveEvent,
                child: Text(isEditMode ? 'Update Event' : 'Create Event'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _calculateDuration() {
    final duration = _endTime.difference(_startTime);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours == 0) {
      return '$minutes minutes';
    } else if (minutes == 0) {
      return '$hours hour${hours > 1 ? 's' : ''}';
    } else {
      return '$hours hour${hours > 1 ? 's' : ''} $minutes minutes';
    }
  }
}
