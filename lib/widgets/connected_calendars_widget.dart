import 'package:flutter/material.dart';
import 'package:scheduler/models/integration_models.dart';

class ConnectedCalendarsWidget extends StatelessWidget {
  final List<CalendarIntegration> calendars;
  final VoidCallback? onManage;
  final bool compact;

  const ConnectedCalendarsWidget({
    Key? key,
    required this.calendars,
    this.onManage,
    this.compact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (calendars.isEmpty) {
      return const SizedBox.shrink();
    }

    if (compact) {
      // Show as a row of small icons
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Text(
              'Connected:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(width: 8),
            Row(
              children: calendars.map((cal) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _CalendarBadge(calendar: cal),
                );
              }).toList(),
            ),
            if (onManage != null) ...[
              const Spacer(),
              GestureDetector(
                onTap: onManage,
                child: const Icon(Icons.edit, size: 14, color: Colors.blue),
              ),
            ],
          ],
        ),
      );
    }

    // Show as full widget with better details
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Connected Calendars',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (onManage != null)
                  GestureDetector(
                    onTap: onManage,
                    child: const Icon(Icons.edit, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ...calendars.map((cal) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: cal.isActive ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cal.platform,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            cal.email,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    if (cal.isActive)
                      const Chip(
                        label: Text('Active', style: TextStyle(fontSize: 10)),
                        padding: EdgeInsets.symmetric(horizontal: 8),
                      )
                    else
                      Chip(
                        label: const Text('Inactive', style: TextStyle(fontSize: 10)),
                        backgroundColor: Colors.grey[200],
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}

class _CalendarBadge extends StatelessWidget {
  final CalendarIntegration calendar;

  const _CalendarBadge({required this.calendar});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: calendar.isActive ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: calendar.isActive ? Colors.green : Colors.grey,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today,
            size: 12,
            color: calendar.isActive ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 4),
          Text(
            calendar.platform,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: calendar.isActive ? Colors.green : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
