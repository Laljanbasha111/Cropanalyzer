import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:charts_flutter/flutter.dart' as charts;
import '../../../core/providers/analytics_provider.dart';
import 'package:intl/intl.dart';

class AnalyticsDashboard extends StatefulWidget {
  const AnalyticsDashboard({Key? key}) : super(key: key);

  @override
  State<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends State<AnalyticsDashboard> {
  bool _isLoading = false;
  String _selectedPeriod = 'Last 30 Days';
  DateTimeRange? _customRange;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    final provider = Provider.of<AnalyticsProvider>(context, listen: false);
    await provider.fetchAnalyticsData(period: _selectedPeriod, range: _customRange);
    setState(() => _isLoading = false);
  }

  Future<void> _filterByPeriod(String period) async {
    setState(() => _selectedPeriod = period);
    if (period == 'Custom Range') {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2023),
        lastDate: DateTime.now(),
      );
      if (picked != null) {
        setState(() => _customRange = picked);
      }
    }
    await _loadAnalytics();
  }

  Future<void> _exportData() async {
    final provider = Provider.of<AnalyticsProvider>(context, listen: false);
    await provider.exportAnalyticsData();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analytics data exported successfully')),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.8), color],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const SizedBox(height: 8),
              Text(value,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(title,
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLineChart(List<charts.Series<dynamic, DateTime>> seriesList) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            const Text('Health Score Trend',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 200,
              child: charts.TimeSeriesChart(
                seriesList,
                animate: true,
                dateTimeFactory: const charts.LocalDateTimeFactory(),
                defaultRenderer: charts.LineRendererConfig(includePoints: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(List<charts.Series<dynamic, String>> seriesList) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            const Text('Crop Type Distribution',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 200,
              child: charts.PieChart(
                seriesList,
                animate: true,
                defaultRenderer: charts.ArcRendererConfig(
                  arcWidth: 60,
                  arcRendererDecorators: [charts.ArcLabelDecorator()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(List<charts.Series<dynamic, String>> seriesList, String title) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 200,
              child: charts.BarChart(
                seriesList,
                animate: true,
                barRendererDecorator: charts.BarLabelDecorator<String>(),
                domainAxis: const charts.OrdinalAxisSpec(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AnalyticsProvider>(context);
    final stats = analytics.stats;
    final lineData = analytics.healthScoreTrend;
    final cropDistribution = analytics.cropDistribution;
    final diseaseFrequency = analytics.diseaseFrequency;
    final monthlyCount = analytics.monthlyAnalysisCount;
    final healthDistribution = analytics.healthScoreDistribution;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAnalytics),
          IconButton(icon: const Icon(Icons.download), onPressed: _exportData),
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: _filterByPeriod,
            itemBuilder: (context) => [
              'Last 7 Days',
              'Last 30 Days',
              'Last 3 Months',
              'Last Year',
              'All Time',
              'Custom Range'
            ]
                .map((e) => PopupMenuItem<String>(
              value: e,
              child: Text(e),
            ))
                .toList(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadAnalytics,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Statistics Overview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                children: [
                  _buildStatCard('Total Analyses', '${stats.totalAnalyses}', Icons.analytics,
                      Colors.green, () {}),
                  _buildStatCard('Healthy Crops', '${stats.healthyPercentage}%',
                      Icons.eco, Colors.blue, () {}),
                  _buildStatCard('Diseases Detected', '${stats.diseasesDetected}',
                      Icons.bug_report, Colors.red, () {}),
                  _buildStatCard('Avg Health Score', '${stats.averageHealthScore}%',
                      Icons.favorite, Colors.orange, () {}),
                  _buildStatCard('Most Analyzed Crop', stats.mostAnalyzedCrop ?? 'N/A',
                      Icons.agriculture, Colors.teal, () {}),
                  _buildStatCard('Recent Activity', stats.recentActivity ?? 'N/A',
                      Icons.history, Colors.purple, () {}),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Charts & Trends',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildLineChart(lineData),
              const SizedBox(height: 8),
              _buildPieChart(cropDistribution),
              const SizedBox(height: 8),
              _buildBarChart(diseaseFrequency, 'Disease Frequency'),
              const SizedBox(height: 8),
              _buildBarChart(monthlyCount, 'Monthly Analysis Count'),
              const SizedBox(height: 8),
              _buildBarChart(healthDistribution, 'Health Score Distribution'),
              const SizedBox(height: 16),
              const Text('Trend Analysis',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    analytics.trendSummary ??
                        'No significant trends detected in the selected period.',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: ElevatedButton.icon(
                  onPressed: _exportData,
                  icon: const Icon(Icons.download),
                  label: const Text('Export Analytics Data'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}