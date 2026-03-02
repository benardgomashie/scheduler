import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myapp/providers/schedule_provider.dart';
import 'package:myapp/models/wellness_metrics.dart';
import 'package:myapp/widgets/wellness_dashboard_widget.dart';

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({Key? key}) : super(key: key);

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  WellnessSummary? _wellnessSummary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadWellnessData();
  }

  void _loadWellnessData() {
    final scheduleProvider = context.read<ScheduleProvider>();
    // Generate wellness summary from current schedule
    // In production, would call WellnessService.generateWeeklySummary()
    setState(() {
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellness & Insights'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.dashboard)),
            Tab(text: 'Patterns', icon: Icon(Icons.trending_up)),
            Tab(text: 'Recommendations', icon: Icon(Icons.lightbulb)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Overview Tab
                WellnessDashboardWidget(
                  summary: _wellnessSummary ?? _defaultSummary(),
                  onViewDetails: () {
                    _tabController.animateTo(1);
                  },
                ),

                // Patterns Tab
                _PatternsTab(summary: _wellnessSummary ?? _defaultSummary()),

                // Recommendations Tab
                _RecommendationsTab(summary: _wellnessSummary ?? _defaultSummary()),
              ],
            ),
    );
  }

  WellnessSummary _defaultSummary() {
    return WellnessSummary(
      weekStartDate: DateTime.now().subtract(Duration(days: 7)),
      weekEndDate: DateTime.now(),
      burnoutMetrics: BurnoutMetrics(
        burnoutScore: 0.4,
        burnoutLevel: BurnoutLevel.caution,
        consecutiveHighLoadDays: 2,
        sleepDeficitDays: 1,
        averageDailyWorkHours: 8.5,
        averageSleepHours: 7.5,
        riskFactors: [],
        recommendations: [],
      ),
      balanceScore: LifeBalanceScore(
        overallBalance: 0.73,
        categoryDistribution: {},
        categoryScores: {},
        observations: [],
        recommendations: {},
      ),
      adherenceMetrics: AdherenceMetrics(
        adherenceRate: 0.82,
        onTimeRate: 0.88,
        totalPlannedThisWeek: 25,
        totalCompletedThisWeek: 20,
        totalSkippedThisWeek: 2,
        totalPostponedThisWeek: 3,
        categoryAdherence: {},
        timeWindowAdherence: {},
        insights: ['Good week overall'],
      ),
      overallWellnessScore: 0.75,
      topInsights: [],
      actionItems: [],
    );
  }
}

class _PatternsTab extends StatelessWidget {
  final WellnessSummary summary;

  const _PatternsTab({required this.summary});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Work Pattern
          _PatternCard(
            title: 'Work Patterns',
            icon: Icons.work,
            children: [
              _PatternRow(
                label: 'Average Daily Hours',
                value: '${summary.burnoutMetrics.averageDailyWorkHours.toStringAsFixed(1)}h',
                target: '8h',
              ),
              _PatternRow(
                label: 'Highest Load Day',
                value: 'Not tracked',
              ),
              _PatternRow(
                label: 'Most Productive Hour',
                value: '10 AM',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Sleep Pattern
          _PatternCard(
            title: 'Sleep Patterns',
            icon: Icons.nights_stay,
            children: [
              _PatternRow(
                label: 'Average Sleep',
                value: '${summary.burnoutMetrics.averageSleepHours.toStringAsFixed(1)}h',
                target: '8h',
              ),
              _PatternRow(
                label: 'Sleep Days (7h+)',
                value: '${7 - summary.burnoutMetrics.sleepDeficitDays}/7',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Completion Pattern
          _PatternCard(
            title: 'Completion Patterns',
            icon: Icons.check_circle,
            children: [
              _PatternRow(
                label: 'Overall Adherence',
                value: '${(summary.adherenceMetrics.adherenceRate * 100).toStringAsFixed(0)}%',
              ),
              _PatternRow(
                label: 'On-Time Rate',
                value: '${(summary.adherenceMetrics.onTimeRate * 100).toStringAsFixed(0)}%',
              ),
              _PatternRow(
                label: 'Postponed This Week',
                value: '${summary.adherenceMetrics.totalPostponedThisWeek} tasks',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Category Breakdown
          _PatternCard(
            title: 'Category Distribution',
            icon: Icons.pie_chart,
            children: [
              ...summary.balanceScore.categoryDistribution.entries
                  .map((entry) => _PatternRow(
                        label: _capitalize(entry.key.name),
                        value: '${(entry.value * 100).toStringAsFixed(0)}%',
                      ))
                  .toList(),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecommendationsTab extends StatelessWidget {
  final WellnessSummary summary;

  const _RecommendationsTab({required this.summary});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Burnout Recommendations
          if (summary.burnoutMetrics.recommendations.isNotEmpty) ...[
            Text(
              'Burnout Prevention',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...summary.burnoutMetrics.recommendations
                .map((rec) => _RecommendationTile(
                      title: rec,
                      icon: Icons.local_fire_department,
                      color: Colors.red,
                    ))
                .toList(),
            const SizedBox(height: 24),
          ],

          // Balance Recommendations
          Text(
            'Life Balance Improvements',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ...summary.balanceScore.recommendations.entries
              .where((e) => e.value != 'Good balance')
              .map((entry) => _RecommendationTile(
                    title: entry.value,
                    icon: Icons.balance,
                    color: Colors.blue,
                    category: entry.key.name,
                  ))
              .toList(),
          const SizedBox(height: 24),

          // General Insights
          Text(
            'This Week\'s Key Learnings',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ...summary.adherenceMetrics.insights
              .map((insight) => _InsightBox(text: insight))
              .toList(),
        ],
      ),
    );
  }
}

class _PatternCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _PatternCard({
    required this.title,
    required this.icon,
    required this.children,
  });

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
                Icon(icon, color: Colors.blue, size: 20),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PatternRow extends StatelessWidget {
  final String label;
  final String value;
  final String? target;

  const _PatternRow({
    required this.label,
    required this.value,
    this.target,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (target != null)
                Text(
                  'Target: $target',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: Colors.grey.shade500,
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? category;

  const _RecommendationTile({
    required this.title,
    required this.icon,
    required this.color,
    this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade800,
                      ),
                ),
                if (category != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _capitalize(category!),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightBox extends StatelessWidget {
  final String text;

  const _InsightBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        border: Border.all(color: Colors.green.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline, color: Colors.green, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.green.shade900,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

String _capitalize(String value) => '${value[0].toUpperCase()}${value.substring(1)}';
