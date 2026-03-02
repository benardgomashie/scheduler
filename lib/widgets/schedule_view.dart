import 'package:flutter/material.dart';
import 'package:myapp/models/event.dart';
import 'event_card.dart';

class ScheduleView extends StatelessWidget {
  final DateTime selectedDate;
  final List<Event> events;
  final VoidCallback? onAddEvent;
  final Function(Event)? onEditEvent;
  final Function(String)? onDeleteEvent;
  final VoidCallback? onPreviousDay;
  final VoidCallback? onNextDay;
  final VoidCallback? onToday;

  const ScheduleView({
    Key? key,
    required this.selectedDate,
    required this.events,
    this.onAddEvent,
    this.onEditEvent,
    this.onDeleteEvent,
    this.onPreviousDay,
    this.onNextDay,
    this.onToday,
  }) : super(key: key);

  String _formatDate(DateTime date) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isToday = DateTime.now().year == selectedDate.year &&
        DateTime.now().month == selectedDate.month &&
        DateTime.now().day == selectedDate.day;

    final sortedEvents = [...events]..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Column(
      children: [
        // Date navigation header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: onPreviousDay,
                    tooltip: 'Previous day',
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          _formatDate(selectedDate),
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        if (!isToday)
                          TextButton(
                            onPressed: onToday,
                            child: const Text('Go to today'),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: onNextDay,
                    tooltip: 'Next day',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: onAddEvent,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Event'),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Events list
        Expanded(
          child: sortedEvents.isEmpty
              ? Center(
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
                        'No events for this day',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap the button above to add an event',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sortedEvents.length,
                  itemBuilder: (context, index) {
                    final event = sortedEvents[index];
                    return EventCard(
                      event: event,
                      onTap: () => onEditEvent?.call(event),
                      onDelete: () => onDeleteEvent?.call(event.id),
                    );
                  },
                ),
        ),
        // Summary footer
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Colors.grey.withOpacity(0.3)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily Summary',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SummaryItem(
                    label: 'Events',
                    value: '${sortedEvents.length}',
                  ),
                  _SummaryItem(
                    label: 'Completed',
                    value: '${sortedEvents.where((e) => e.status == EventStatus.completed).length}',
                  ),
                  _SummaryItem(
                    label: 'Total Duration',
                    value: _calculateTotalDuration(sortedEvents),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _calculateTotalDuration(List<Event> eventList) {
    final totalMinutes = eventList.fold<int>(
        0, (sum, event) => sum + event.durationMinutes);
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) {
      return '${minutes}m';
    } else if (minutes == 0) {
      return '${hours}h';
    } else {
      return '${hours}h ${minutes}m';
    }
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}
