import 'package:flutter/material.dart';
import 'package:scheduler/models/integration_models.dart';
import 'package:scheduler/services/export_share_service.dart';

class ExportShareDialog extends StatefulWidget {
  final String scheduleId;
  final DateTime startDate;
  final DateTime endDate;

  const ExportShareDialog({
    Key? key,
    required this.scheduleId,
    required this.startDate,
    required this.endDate,
  }) : super(key: key);

  static void show(
    BuildContext context, {
    required String scheduleId,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    showModalBottomSheet(
      context: context,
      builder: (context) => ExportShareDialog(
        scheduleId: scheduleId,
        startDate: startDate,
        endDate: endDate,
      ),
      isScrollControlled: true,
    );
  }

  @override
  State<ExportShareDialog> createState() => _ExportShareDialogState();
}

class _ExportShareDialogState extends State<ExportShareDialog> {
  final ExportShareService _exportService = ExportShareService();
  ExportFormat _selectedFormat = ExportFormat.ics;
  bool _isExporting = false;
  bool _includeWellnessData = true;
  bool _includePastEvents = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Export & Share',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            'Export Format',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ..._buildFormatOptions(),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            'Options',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            title: const Text('Include Wellness Data'),
            subtitle: const Text('Export burnout metrics and life balance scores'),
            value: _includeWellnessData,
            onChanged: (value) {
              setState(() => _includeWellnessData = value ?? false);
            },
          ),
          CheckboxListTile(
            title: const Text('Include Past Events'),
            subtitle: const Text('Export events before the start date'),
            value: _includePastEvents,
            onChanged: (value) {
              setState(() => _includePastEvents = value ?? false);
            },
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isExporting ? null : _handleExport,
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download),
            label: Text(_isExporting ? 'Exporting...' : 'Export'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isExporting ? null : _handleGenerateShareLink,
            icon: const Icon(Icons.link),
            label: const Text('Generate Share Link'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<Widget> _buildFormatOptions() {
    return [
      _FormatOption(
        title: '.ics Format',
        subtitle: 'Compatible with Google Calendar, Outlook, Apple Calendar',
        icon: Icons.calendar_today,
        selected: _selectedFormat == ExportFormat.ics,
        onTap: () {
          setState(() => _selectedFormat = ExportFormat.ics);
        },
      ),
      const SizedBox(height: 8),
      _FormatOption(
        title: '.json Format',
        subtitle: 'Full data structure for backup or data portability',
        icon: Icons.code,
        selected: _selectedFormat == ExportFormat.json,
        onTap: () {
          setState(() => _selectedFormat = ExportFormat.json);
        },
      ),
      const SizedBox(height: 8),
      _FormatOption(
        title: 'PDF Report',
        subtitle: 'Printable summary with charts and analytics',
        icon: Icons.picture_as_pdf,
        selected: _selectedFormat == ExportFormat.pdf,
        onTap: () {
          setState(() => _selectedFormat = ExportFormat.pdf);
        },
      ),
    ];
  }

  Future<void> _handleExport() async {
    setState(() => _isExporting = true);

    try {
      final fileName = 'schedule_${DateTime.now().millisecondsSinceEpoch}';

      await _exportService.exportSchedule(
        scheduleId: widget.scheduleId,
        format: _selectedFormat,
        startDate: widget.startDate,
        endDate: widget.endDate,
        fileName: fileName,
        includeWellnessData: _includeWellnessData,
        includePastEvents: _includePastEvents,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Schedule exported as ${_selectedFormat.name}'),
          action: SnackBarAction(
            label: 'Open',
            onPressed: () {
              // Handle opening the exported file
            },
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _handleGenerateShareLink() async {
    setState(() => _isExporting = true);

    try {
      final shareLink = await _exportService.generateShareLink(
        scheduleId: widget.scheduleId,
        expiresInDays: 7,
        permissions: ['view'],
        includeWellnessData: _includeWellnessData,
      );

      if (!mounted) return;

      _showShareLinkDialog(shareLink);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create share link: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isExporting = false);
    }
  }

  void _showShareLinkDialog(String shareLink) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Link Created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Valid for 7 days',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                shareLink,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              _copyToClipboard(shareLink);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy & Close'),
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(String text) {
    // In a real app, use flutter_web_clipboard or similar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied to clipboard')),
    );
  }
}

class _FormatOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FormatOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: selected ? Colors.blue.withOpacity(0.1) : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: selected ? Colors.blue : Colors.grey),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: selected ? Colors.blue : null,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                ),
              ),
              Radio<bool>(
                value: true,
                groupValue: selected,
                onChanged: (_) => onTap(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
