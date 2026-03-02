import 'package:flutter/material.dart';
import 'package:scheduler/models/integration_models.dart';
import 'package:scheduler/services/calendar_sync_service.dart';
import 'package:scheduler/services/notification_service.dart';

class IntegrationsScreen extends StatefulWidget {
  const IntegrationsScreen({Key? key}) : super(key: key);

  @override
  State<IntegrationsScreen> createState() => _IntegrationsScreenState();
}

class _IntegrationsScreenState extends State<IntegrationsScreen> {
  final CalendarSyncService _syncService = CalendarSyncService();
  final NotificationService _notificationService = NotificationService();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Integrations'),
          elevation: 0,
          bottom: TabBar(
            tabs: const [
              Tab(text: 'Calendars', icon: Icon(Icons.calendar_today)),
              Tab(text: 'Notifications', icon: Icon(Icons.notifications)),
              Tab(text: 'Import/Export', icon: Icon(Icons.download)),
              Tab(text: 'Sharing', icon: Icon(Icons.share)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _CalendarsTab(syncService: _syncService),
            _NotificationsTab(notificationService: _notificationService),
            _ImportExportTab(),
            _SharingTab(),
          ],
        ),
      ),
    );
  }
}

class _CalendarsTab extends StatefulWidget {
  final CalendarSyncService syncService;

  const _CalendarsTab({required this.syncService});

  @override
  State<_CalendarsTab> createState() => _CalendarsTabState();
}

class _CalendarsTabState extends State<_CalendarsTab> {
  List<CalendarIntegration> _integrations = [];

  @override
  void initState() {
    super.initState();
    _loadIntegrations();
  }

  void _loadIntegrations() {
    setState(() {
      _integrations = widget.syncService.getIntegrations('current-user');
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Connected Calendars',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          if (_integrations.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.calendar_today, size: 48, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      'No calendars connected',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(_integrations.length, (index) {
              final cal = _integrations[index];
              return _CalendarCard(
                integration: cal,
                onDisconnect: () async {
                  await widget.syncService.disconnectCalendar(cal.id);
                  _loadIntegrations();
                },
              );
            }),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showConnectDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Connect Calendar'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }

  void _showConnectDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Google Calendar'),
            subtitle: const Text('Sync with Google Calendar'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Google Calendar integration coming soon')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Outlook Calendar'),
            subtitle: const Text('Sync with Microsoft Outlook'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Outlook integration coming soon')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.link),
            title: const Text('iCal URL'),
            subtitle: const Text('Import from iCal feed'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('iCal import coming soon')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CalendarCard extends StatelessWidget {
  final CalendarIntegration integration;
  final VoidCallback onDisconnect;

  const _CalendarCard({
    required this.integration,
    required this.onDisconnect,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        integration.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        integration.email,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: integration.isActive ? Colors.green.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    integration.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      fontSize: 12,
                      color: integration.isActive ? Colors.green : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Platform: ${integration.platform}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  'Last synced: ${integration.lastSyncedAt != null ? _formatTime(integration.lastSyncedAt!) : 'Never'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                        fontSize: 10,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sync started')),
                    );
                  },
                  child: const Text('Sync Now'),
                ),
                TextButton(
                  onPressed: onDisconnect,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                  child: const Text('Disconnect'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}

class _NotificationsTab extends StatefulWidget {
  final NotificationService notificationService;

  const _NotificationsTab({required this.notificationService});

  @override
  State<_NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<_NotificationsTab> {
  late bool _notificationsEnabled = true;
  late int _minutesBefore = 15;
  late bool _soundEnabled = true;
  late bool _vibrationEnabled = true;
  late bool _muteWeekends = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notification Settings',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Notifications'),
                    value: _notificationsEnabled,
                    onChanged: (value) {
                      setState(() => _notificationsEnabled = value);
                    },
                  ),
                  if (_notificationsEnabled) ...[
                    const Divider(),
                    const SizedBox(height: 8),
                    Text('Remind me before:', style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [5, 10, 15, 30, 60].map((minutes) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() => _minutesBefore = minutes);
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: _minutesBefore == minutes ? Colors.blue : null,
                              ),
                              child: Text(
                                '$minutes min',
                                style: TextStyle(
                                  color: _minutesBefore == minutes ? Colors.white : null,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Sound'),
                      value: _soundEnabled,
                      onChanged: (value) {
                        setState(() => _soundEnabled = value);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Vibration'),
                      value: _vibrationEnabled,
                      onChanged: (value) {
                        setState(() => _vibrationEnabled = value);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Mute on Weekends'),
                      value: _muteWeekends,
                      onChanged: (value) {
                        setState(() => _muteWeekends = value);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings saved')),
              );
            },
            label: const Text('Save Settings'),
            icon: const Icon(Icons.save),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportExportTab extends StatelessWidget {
  const _ImportExportTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Export Schedule',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('iCal Format'),
            subtitle: const Text('Export as .ics file for calendar apps'),
            trailing: const Icon(Icons.arrow_forward),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Export to iCal coming soon')),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart),
            title: const Text('CSV Format'),
            subtitle: const Text('Export as spreadsheet'),
            trailing: const Icon(Icons.arrow_forward),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Export to CSV coming soon')),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('JSON Format'),
            subtitle: const Text('Export as JSON data'),
            trailing: const Icon(Icons.arrow_forward),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Export to JSON coming soon')),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Import Schedule',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Import feature coming soon')),
            ),
            icon: const Icon(Icons.upload_file),
            label: const Text('Import From File'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}

class _SharingTab extends StatefulWidget {
  const _SharingTab();

  @override
  State<_SharingTab> createState() => _SharingTabState();
}

class _SharingTabState extends State<_SharingTab> {
  final List<Map<String, String>> _shares = [];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Share Schedule',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          if (_shares.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.share_outlined, size: 48, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      'No active shares',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(_shares.length, (index) {
              final share = _shares[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(share['email'] ?? ''),
                  subtitle: Text(share['permission'] ?? 'View only'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () {
                      setState(() => _shares.removeAt(index));
                    },
                  ),
                ),
              );
            }),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _showShareDialog(context),
            icon: const Icon(Icons.person_add),
            label: const Text('Create Share Link'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }

  void _showShareDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Share Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Email address',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButton<String>(
              items: const [
                DropdownMenuItem(value: 'view', child: Text('View only')),
                DropdownMenuItem(value: 'edit', child: Text('Can edit')),
              ],
              onChanged: (_) {},
              isExpanded: true,
              hint: const Text('Permission level'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _shares.add({
                  'email': 'someone@example.com',
                  'permission': 'View only',
                });
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share link created')),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
