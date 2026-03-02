import 'package:flutter/material.dart';

class NotificationPreferencesWidget extends StatelessWidget {
  final Map<String, dynamic> preferences;
  final VoidCallback? onEdit;

  const NotificationPreferencesWidget({
    Key? key,
    required this.preferences,
    this.onEdit,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final enabled = preferences['enabled'] as bool? ?? true;
    final minutesBefore = preferences['minutesBefore'] as int? ?? 15;
    final soundEnabled = preferences['soundEnabled'] as bool? ?? true;
    final vibrationEnabled = preferences['vibrationEnabled'] as bool? ?? true;
    final muteWeekends = preferences['muteWeekends'] as bool? ?? false;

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
                  'Notifications',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                if (onEdit != null)
                  GestureDetector(
                    onTap: onEdit,
                    child: const Icon(Icons.edit, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (enabled)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PreferenceRow(
                    icon: Icons.schedule,
                    label: 'Remind me before',
                    value: '$minutesBefore minutes',
                  ),
                  const SizedBox(height: 8),
                  if (soundEnabled)
                    const _PreferenceRow(
                      icon: Icons.volume_up,
                      label: 'Sound',
                      value: 'Enabled',
                    ),
                  const SizedBox(height: 8),
                  if (vibrationEnabled)
                    const _PreferenceRow(
                      icon: Icons.vibration,
                      label: 'Vibration',
                      value: 'Enabled',
                    ),
                  if (muteWeekends) ...[
                    const SizedBox(height: 8),
                    const _PreferenceRow(
                      icon: Icons.weekend,
                      label: 'Mute on weekends',
                      value: 'Yes',
                    ),
                  ],
                ],
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: const Text(
                  'Notifications are disabled',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _PreferenceRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ),
        Text(
          value,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }
}
