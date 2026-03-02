import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:scheduler/providers/schedule_provider.dart';
import 'package:scheduler/widgets/schedule_view.dart';
import 'package:scheduler/models/event.dart';
import 'package:scheduler/models/schedule.dart';
import 'package:scheduler/widgets/export_share_dialog.dart';
import 'event_create_screen.dart';
import 'conflicts_screen.dart';
import 'wellness_screen.dart';
import 'integrations_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({Key? key}) : super(key: key);

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    // Load schedules for current user (in production, use actual user ID)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScheduleProvider>().loadUserSchedules('demo-user');
      // Create demo schedule if needed
      _ensureDemoSchedule();
    });
  }

  Future<void> _ensureDemoSchedule() async {
    final provider = context.read<ScheduleProvider>();
    if (provider.currentSchedule == null) {
      final demoSchedule = Schedule(
        id: 'demo-schedule',
        userId: 'demo-user',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await provider.createSchedule(demoSchedule);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ScheduleProvider>(
      builder: (context, scheduleProvider, child) {
        if (scheduleProvider.isLoading && scheduleProvider.currentSchedule == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Schedule'),
            ),
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (scheduleProvider.currentSchedule == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Schedule'),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 64,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No schedules found',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => _createNewSchedule(context),
                    child: const Text('Create Schedule'),
                  ),
                ],
              ),
            ),
          );
        }

        final events = scheduleProvider.eventsForSelectedDate;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Schedule'),
            actions: [
              // Wellness indicator
              IconButton(
                icon: const Icon(Icons.favorite_border),
                onPressed: () {
                  scheduleProvider.updateWellnessMetrics();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const WellnessScreen(),
                    ),
                  );
                },
                tooltip: 'View wellness & insights',
              ),
              // Show conflict indicator badge
              if (scheduleProvider.criticalConflictCount > 0 ||
                  scheduleProvider.warningConflictCount > 0)
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.warning_amber),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const ConflictsScreen(),
                        ),
                      ),
                      tooltip: 'View conflicts',
                    ),
                    if (scheduleProvider.criticalConflictCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '${scheduleProvider.criticalConflictCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => ExportShareDialog.show(
                  context,
                  scheduleId: scheduleProvider.currentSchedule!.id,
                  startDate: scheduleProvider.selectedDate.subtract(const Duration(days: 30)),
                  endDate: scheduleProvider.selectedDate.add(const Duration(days: 30)),
                ),
                tooltip: 'Export & Share',
              ),
              if (scheduleProvider.connectedCalendars.isNotEmpty)
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.cloud_sync),
                      onPressed: () => scheduleProvider.syncCalendars(),
                      tooltip: 'Sync calendars',
                    ),
                    if (scheduleProvider.isSyncing)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.blue[300]),
                          ),
                        ),
                      ),
                  ],
                ),
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const IntegrationsScreen(),
                  ),
                ),
                tooltip: 'Integrations & Settings',
              ),
              IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () => _showScheduleOptions(context),
                tooltip: 'More options',
              ),
            ],
          ),
          body: ScheduleView(
            selectedDate: scheduleProvider.selectedDate,
            events: events,
            onAddEvent: () => _navigateToCreateEvent(context),
            onEditEvent: (event) => _navigateToEditEvent(context, event),
            onDeleteEvent: (eventId) => _confirmDeleteEvent(context, eventId),
            onPreviousDay: scheduleProvider.goToPreviousDay,
            onNextDay: scheduleProvider.goToNextDay,
            onToday: scheduleProvider.goToToday,
          ),
        );
      },
    );
  }

  Future<void> _navigateToCreateEvent(BuildContext context) async {
    final result = await Navigator.of(context).push<Event>(
      MaterialPageRoute(
        builder: (context) => EventCreateScreen(
          initialDate: context.read<ScheduleProvider>().selectedDate,
        ),
      ),
    );

    if (result != null) {
      if (!mounted) return;
      final success = await context.read<ScheduleProvider>().addEvent(result);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event added successfully')),
        );
      }
    }
  }

  Future<void> _navigateToEditEvent(BuildContext context, Event event) async {
    final result = await Navigator.of(context).push<Event>(
      MaterialPageRoute(
        builder: (context) => EventCreateScreen(
          initialDate: event.startTime,
          initialEvent: event,
        ),
      ),
    );

    if (result != null) {
      if (!mounted) return;
      final success = await context.read<ScheduleProvider>().updateEvent(result);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event updated successfully')),
        );
      }
    }
  }

  Future<void> _confirmDeleteEvent(BuildContext context, String eventId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ?? false;

    if (confirmed && mounted) {
      final success = await context.read<ScheduleProvider>().removeEvent(eventId);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event deleted')),
        );
      }
    }
  }

  Future<void> _createNewSchedule(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _SchedulleNameDialog(),
    );

    if (name != null && mounted) {
      final newSchedule = Schedule(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: 'demo-user',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final scheduleId =
          await context.read<ScheduleProvider>().createSchedule(newSchedule);
      if (scheduleId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Schedule created')),
        );
      }
    }
  }

  void _showScheduleOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('New Schedule'),
              onTap: () {
                Navigator.pop(context);
                _createNewSchedule(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.list),
              title: const Text('View All Schedules'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Show all schedules
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SchedulleNameDialog extends StatefulWidget {
  @override
  State<_SchedulleNameDialog> createState() => _SchedulleNameDialogState();
}

class _SchedulleNameDialogState extends State<_SchedulleNameDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Schedule'),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          hintText: 'Schedule name',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Create'),
        ),
      ],
    );
  }
}
