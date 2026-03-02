import 'package:flutter/material.dart';
import 'package:myapp/models/wellness_metrics.dart';

/// Displays wellness summary with burnout, balance, and adherence metrics
class WellnessDashboardWidget extends StatelessWidget {
  final WellnessSummary summary;
  final VoidCallback onViewDetails;

  const WellnessDashboardWidget({
    required this.summary,
    required this.onViewDetails,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overall Wellness Score
          _OverallScoreCard(summary: summary, onTap: onViewDetails),
          const SizedBox(height: 24),

          // Burnout Status
          _BurnoutCard(metrics: summary.burnoutMetrics),
          const SizedBox(height: 16),

          // Life Balance
          _BalanceCard(score: summary.balanceScore),
          const SizedBox(height: 16),

          // Adherence
          _AdherenceCard(metrics: summary.adherenceMetrics),
          const SizedBox(height: 24),

          // Top Insights
          if (summary.topInsights.isNotEmpty) ...[
            Text(
              'Key Observations',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...summary.topInsights.map((insight) => _InsightTile(insight: insight)),
            const SizedBox(height: 24),
          ],

          // Action Items
          if (summary.actionItems.isNotEmpty) ...[
            Text(
              'Recommended Actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...summary.actionItems.map((action) => _ActionTile(action: action)),
          ],
        ],
      ),
    );
  }
}

class _OverallScoreCard extends StatelessWidget {
  final WellnessSummary summary;
  final VoidCallback onTap;

  const _OverallScoreCard({required this.summary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final score = summary.overallWellnessScore;
    final color = score > 0.75
        ? Colors.green
        : score > 0.5
            ? Colors.orange
            : Colors.red;

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 4,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Overall Wellness Score',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.grey.shade700,
                      fontSize: 12,
                    ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${(score * 100).toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _getHealthLabel(score),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  _ScoreGauge(score: score),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Week of ${summary.weekStartDate.month}/${summary.weekStartDate.day}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getHealthLabel(double score) {
    if (score > 0.85) return 'Optimal';
    if (score > 0.70) return 'Good';
    if (score > 0.50) return 'Fair';
    return 'Needs Attention';
  }
}

class _ScoreGauge extends StatelessWidget {
  final double score;

  const _ScoreGauge({required this.score});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background circle
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.shade200,
            ),
          ),
          // Progress circle
          CircularProgressIndicator(
            value: score,
            strokeWidth: 8,
            valueColor: AlwaysStoppedAnimation(
              score > 0.75
                  ? Colors.green
                  : score > 0.5
                      ? Colors.orange
                      : Colors.red,
            ),
            backgroundColor: Colors.transparent,
          ),
          // Center text
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${(score * 100).toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'score',
                  style: TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BurnoutCard extends StatelessWidget {
  final BurnoutMetrics metrics;

  const _BurnoutCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final color = metrics.isCritical
        ? Colors.red
        : metrics.isWarning
            ? Colors.orange
            : Colors.green;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_fire_department, color: color, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Burnout Risk',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    metrics.burnoutLevel.name.capitalize(),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: metrics.burnoutScore,
              minHeight: 6,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation(color),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Daily Work',
                    value: '${metrics.averageDailyWorkHours.toStringAsFixed(1)}h',
                    subtitle: '(Target: 8h)',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Sleep Avg',
                    value: '${metrics.averageSleepHours.toStringAsFixed(1)}h',
                    subtitle: '(Need: 7-9h)',
                  ),
                ),
              ],
            ),
            if (metrics.riskFactors.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...metrics.riskFactors.map(
                (factor) => _BulletPoint(text: factor, color: Colors.orange),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final LifeBalanceScore score;

  const _BalanceCard({required this.score});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.balance, color: Colors.blue, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Life Balance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Text(
                  score.balanceLevel,
                  style: TextStyle(
                    color: score.overallBalance > 0.75 ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: score.overallBalance,
              minHeight: 6,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation(Colors.blue),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: score.categoryScores.entries.map((entry) {
                return _CategoryBadge(
                  category: entry.key.name,
                  score: entry.value,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdherenceCard extends StatelessWidget {
  final AdherenceMetrics metrics;

  const _AdherenceCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final color = metrics.adherenceRate > 0.8
        ? Colors.green
        : metrics.adherenceRate > 0.6
            ? Colors.orange
            : Colors.red;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: color, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Adherence',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Text(
                  metrics.quality,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Completion',
                    value: '${(metrics.adherenceRate * 100).toStringAsFixed(0)}%',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'On-time',
                    value: '${(metrics.onTimeRate * 100).toStringAsFixed(0)}%',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Completed',
                    value: metrics.totalCompletedThisWeek,
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: 'Skipped',
                    value: metrics.totalSkippedThisWeek,
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: 'Postponed',
                    value: metrics.totalPostponedThisWeek,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  final String insight;

  const _InsightTile({required this.insight});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          border: Border.all(color: Colors.blue.shade200),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info, size: 16, color: Colors.blue.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                insight,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.blue.shade900,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String action;

  const _ActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          border: Border.all(color: Colors.green.shade200),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lightbulb_outline, size: 16, color: Colors.green.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                action,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.green.shade900,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;

  const _MetricTile({
    required this.label,
    required this.value,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontSize: 10,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 8,
                    color: Colors.grey.shade500,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;

  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: Colors.grey.shade600,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String category;
  final double score;

  const _CategoryBadge({required this.category, required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score > 0.8 ? Colors.green : score > 0.5 ? Colors.orange : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '${category.capitalize()} ${(score * 100).toStringAsFixed(0)}%',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _BulletPoint extends StatelessWidget {
  final String text;
  final Color color;

  const _BulletPoint({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 8),
            child: CircleAvatar(
              radius: 3,
              backgroundColor: color,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

extension StringExt on String {
  String capitalize() => '${this[0].toUpperCase()}${substring(1)}';
}
