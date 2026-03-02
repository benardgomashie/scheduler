import 'package:flutter/material.dart';
import 'package:myapp/models/conflict.dart';

class ConflictCard extends StatelessWidget {
  final ScheduleConflict conflict;
  final VoidCallback? onDismiss;
  final VoidCallback? onResolve;

  const ConflictCard({
    Key? key,
    required this.conflict,
    this.onDismiss,
    this.onResolve,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: conflict.severity.toFlutterColor(),
              width: 4,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          conflict.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: conflict.severity.toFlutterColor(),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          conflict.description,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(_getSeverityLabel(conflict.severity)),
                    backgroundColor:
                        conflict.severity.toFlutterColor().withOpacity(0.3),
                    labelStyle: TextStyle(
                      color: conflict.severity.toFlutterColor(),
                      fontWeight: FontWeight.bold,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              if (conflict.suggestedResolution != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Suggestion',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        conflict.suggestedResolution!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
              if (conflict.affectedEvents.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Affected Events:',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 4),
                ...conflict.affectedEvents.map((event) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Text(
                    '• ${event.title}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onDismiss != null)
                    TextButton(
                      onPressed: onDismiss,
                      child: const Text('OK'),
                    ),
                  const SizedBox(width: 8),
                  if (onResolve != null)
                    ElevatedButton(
                      onPressed: onResolve,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                      ),
                      child: const Text('Resolve'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getSeverityLabel(Severity severity) {
    switch (severity) {
      case Severity.info:
        return 'INFO';
      case Severity.warning:
        return 'WARNING';
      case Severity.critical:
        return 'CRITICAL';
    }
  }
}

class ConflictsList extends StatelessWidget {
  final List<ScheduleConflict> conflicts;
  final VoidCallback? onClear;

  const ConflictsList({
    Key? key,
    required this.conflicts,
    this.onClear,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (conflicts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle,
              size: 64,
              color: Colors.green.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No conflicts!',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Your schedule looks good.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    final critical =
        conflicts.where((c) => c.severity == Severity.critical).toList();
    final warning = conflicts.where((c) => c.severity == Severity.warning).toList();
    final info = conflicts.where((c) => c.severity == Severity.info).toList();

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (critical.isNotEmpty) ...[
              Text(
                'Critical Issues (${critical.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...critical.map((c) => ConflictCard(conflict: c)),
              const SizedBox(height: 16),
            ],
            if (warning.isNotEmpty) ...[
              Text(
                'Warnings (${warning.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...warning.map((c) => ConflictCard(conflict: c)),
              const SizedBox(height: 16),
            ],
            if (info.isNotEmpty) ...[
              Text(
                'Notes (${info.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...info.map((c) => ConflictCard(conflict: c)),
            ],
          ],
        ),
      ),
    );
  }
}
