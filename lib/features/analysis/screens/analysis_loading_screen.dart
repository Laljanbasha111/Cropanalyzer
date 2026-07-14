import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

class AnalysisLoadingScreen extends StatefulWidget {
  final String imagePath;
  const AnalysisLoadingScreen({super.key, required this.imagePath});

  @override
  State<AnalysisLoadingScreen> createState() => _AnalysisLoadingScreenState();
}

class _AnalysisLoadingScreenState extends State<AnalysisLoadingScreen> {
  double _progress = 0.0;
  String _status = 'Uploading image...';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _simulateAnalysis();
  }

  void _simulateAnalysis() {
    const totalDuration = 5;
    int elapsed = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      elapsed++;
      setState(() {
        _progress = elapsed / totalDuration;
        if (elapsed == 1) _status = 'Analyzing crop data...';
        if (elapsed == 3) _status = 'Processing AI results...';
        if (elapsed == 5) {
          _status = 'Analysis complete!';
          _timer?.cancel();
          Future.delayed(const Duration(milliseconds: 800), () {
            if (mounted) {
              context.go('/analysis-result', extra: widget.imagePath);
            }
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(isDark),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.asset(
                  'assets/lottie/ai_processing.json',
                  width: 220,
                  height: 220,
                  repeat: true,
                ),
                const SizedBox(height: 32),
                Text(
                  'AI Crop Analysis in Progress',
                  style: AppTextStyles.h4(isDark)
                      .copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  _status,
                  style: AppTextStyles.bodyMedium(isDark),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                LinearProgressIndicator(
                  value: _progress,
                  color: AppColors.primary,
                  backgroundColor: AppColors.lightBorder,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(height: 16),
                Text(
                  '${(_progress * 100).toStringAsFixed(0)}%',
                  style: AppTextStyles.h5(isDark)
                      .copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// lib/features/analysis/screens/analysis_result_screen.dart
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

class AnalysisResultScreen extends StatefulWidget {
  final String imagePath;
  const AnalysisResultScreen({super.key, required this.imagePath});

  @override
  State<AnalysisResultScreen> createState() => _AnalysisResultScreenState();
}

class _AnalysisResultScreenState extends State<AnalysisResultScreen> {
  late Map<String, dynamic> _results;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _generateResults();
  }

  void _generateResults() {
    final random = Random();
    _results = {
      'cropHealth': 75 + random.nextInt(25),
      'diseaseStatus': random.nextBool() ? 'Detected' : 'Healthy',
      'nitrogenLevel': (2.0 + random.nextDouble() * 3.0).toStringAsFixed(2),
      'biomass': (1.5 + random.nextDouble() * 2.5).toStringAsFixed(2),
      'confidence': 0.85 + random.nextDouble() * 0.1,
      'recommendations': [
        'Apply balanced fertilizer with nitrogen and potassium.',
        'Ensure proper irrigation schedule.',
        'Monitor for pest activity weekly.',
        'Use organic compost to improve soil health.'
      ]
    };
  }

  Future<void> _saveToHistory() async {
    try {
      setState(() => _isSaving = true);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');
      await FirebaseFirestore.instance.collection('analyses').add({
        'userId': user.uid,
        'analysisType': 'AI Crop Analysis',
        'results': _results,
        'imagePath': widget.imagePath,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved to history successfully')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _generatePdfReport() async {
    final pdf = pw.Document();
    final image = pw.MemoryImage(File(widget.imagePath).readAsBytesSync());
    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Crop Analyzer Report',
                style: pw.TextStyle(
                    fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 16),
            pw.Image(image, height: 200),
            pw.SizedBox(height: 16),
            pw.Text('Crop Health: ${_results['cropHealth']}%'),
            pw.Text('Disease Status: ${_results['diseaseStatus']}'),
            pw.Text('Nitrogen Level: ${_results['nitrogenLevel']} mg/kg'),
            pw.Text('Biomass: ${_results['biomass']} kg/m²'),
            pw.SizedBox(height: 16),
            pw.Text('Recommendations:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Bullet(text: _results['recommendations'][0]),
            pw.Bullet(text: _results['recommendations'][1]),
            pw.Bullet(text: _results['recommendations'][2]),
            pw.Bullet(text: _results['recommendations'][3]),
          ],
        ),
      ),
    );
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/crop_analysis_report.pdf');
    await file.writeAsBytes(await pdf.save());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF saved: ${file.path}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confidence = _results['confidence'] as double;
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('AI Analysis Results'),
        backgroundColor: AppColors.primary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(File(widget.imagePath), fit: BoxFit.cover),
            ),
            const SizedBox(height: 24),
            CircularPercentIndicator(
              radius: 80,
              lineWidth: 12,
              percent: confidence.clamp(0.0, 1.0),
              center: Text(
                '${(confidence * 100).toStringAsFixed(1)}%',
                style: AppTextStyles.h4(isDark)
                    .copyWith(color: AppColors.primary),
              ),
              progressColor: AppColors.success,
              backgroundColor: AppColors.lightBorder,
              circularStrokeCap: CircularStrokeCap.round,
            ),
            const SizedBox(height: 16),
            Text('Overall Confidence',
                style: AppTextStyles.bodyMedium(isDark)),
            const SizedBox(height: 24),
            _buildResultCard(
                'Crop Health', '${_results['cropHealth']}%', Icons.eco, isDark),
            _buildResultCard('Disease Status', _results['diseaseStatus'],
                Icons.bug_report, isDark),
            _buildResultCard('Nitrogen Level',
                '${_results['nitrogenLevel']} mg/kg', Icons.science, isDark),
            _buildResultCard('Biomass Estimation',
                '${_results['biomass']} kg/m²', Icons.grass, isDark),
            const SizedBox(height: 16),
            _buildRecommendations(isDark),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => context.go('/analysis-detail',
                      extra: _results),
                  icon: const Icon(Icons.bar_chart),
                  label: const Text('View Details'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary),
                ),
                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveToHistory,
                  icon: const Icon(Icons.save),
                  label: const Text('Save'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => Share.share('Crop Analysis Results:\n'
                      'Health: ${_results['cropHealth']}%\n'
                      'Disease: ${_results['diseaseStatus']}\n'
                      'Nitrogen: ${_results['nitrogenLevel']} mg/kg\n'
                      'Biomass: ${_results['biomass']} kg/m²'),
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.info),
                ),
                ElevatedButton.icon(
                  onPressed: _generatePdfReport,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF Report'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warning),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(
      String title, String value, IconData icon, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(isDark),
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.lightShadows,
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary.withOpacity(0.1),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(title, style: AppTextStyles.bodyMedium(isDark)),
          ),
          Text(value,
              style: AppTextStyles.bodyMedium(isDark)
                  .copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildRecommendations(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(isDark),
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.lightShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recommendations',
              style: AppTextStyles.h5(isDark)
                  .copyWith(color: AppColors.primary)),
          const SizedBox(height: 8),
          ...(_results['recommendations'] as List<String>)
              .map((r) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(r,
                        style: AppTextStyles.bodySmall(isDark))),
              ],
            ),
          ))
              .toList(),
        ],
      ),
    );
  }
}

// lib/features/analysis/screens/analysis_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

class AnalysisDetailScreen extends StatelessWidget {
  final Map<String, dynamic> results;
  const AnalysisDetailScreen({super.key, required this.results});

  Future<void> _exportPdf(BuildContext context) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Detailed Crop Analysis Report',
                style: pw.TextStyle(
                    fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 16),
            pw.Text('Crop Health: ${results['cropHealth']}%'),
            pw.Text('Nitrogen Level: ${results['nitrogenLevel']} mg/kg'),
            pw.Text('Disease Status: ${results['diseaseStatus']}'),
            pw.Text('Biomass: ${results['biomass']} kg/m²'),
            pw.SizedBox(height: 16),
            pw.Text('Recommendations:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ...(results['recommendations'] as List<String>)
                .map((r) => pw.Bullet(text: r))
                .toList(),
          ],
        ),
      ),
    );
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/detailed_crop_report.pdf');
    await file.writeAsBytes(await pdf.save());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('PDF exported: ${file.path}')),
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    final csvData =
        'Parameter,Value\nCrop Health,${results['cropHealth']}%\nNitrogen Level,${results['nitrogenLevel']} mg/kg\nDisease Status,${results['diseaseStatus']}\nBiomass,${results['biomass']} kg/m²';
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/crop_analysis.csv');
    await file.writeAsString(csvData);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('CSV exported: ${file.path}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('Detailed Analysis'),
        backgroundColor: AppColors.primary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildChartCard('Crop Health', _buildCropHealthChart(), isDark),
            _buildChartCard('Nitrogen Level', _buildNitrogenChart(), isDark),
            _buildChartCard('Disease Probability', _buildDiseasePie(), isDark),
            const SizedBox(height: 16),
            _buildRecommendations(isDark),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _exportPdf(context),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Export PDF'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warning),
                ),
                ElevatedButton.icon(
                  onPressed: () => _exportCsv(context),
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Export CSV'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.info),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(String title, Widget chart, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(isDark),
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.lightShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTextStyles.h5(isDark)
                  .copyWith(color: AppColors.primary)),
          const SizedBox(height: 12),
          SizedBox(height: 200, child: chart),
        ],
      ),
    );
  }

  Widget _buildCropHealthChart() {
    final health = results['cropHealth'] as int;
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.center,
        maxY: 100,
        barGroups: [
          BarChartGroupData(x: 0, barRods: [
            BarChartRodData(
                toY: health.toDouble(),
                color: AppColors.success,
                width: 40,
                borderRadius: BorderRadius.circular(8))
          ])
        ],
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, getTitlesWidget: (_) {
                return const Text('Health %');
              })),
        ),
        gridData: FlGridData(show: true),
        borderData: FlBorderData(show: false),
      ),
    );
  }

  Widget _buildNitrogenChart() {
    final nitrogen = double.parse(results['nitrogenLevel']);
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 10,
        lineBarsData: [
          LineChartBarData(
            spots: [
              FlSpot(0, nitrogen - 1),
              FlSpot(1, nitrogen),
              FlSpot(2, nitrogen + 0.5),
              FlSpot(3, nitrogen),
            ],
            isCurved: true,
            color: AppColors.primary,
            barWidth: 4,
            dotData: FlDotData(show: true),
          ),
        ],
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, getTitlesWidget: (_) {
                return const Text('Time');
              })),
        ),
        gridData: FlGridData(show: true),
        borderData: FlBorderData(show: false),
      ),
    );
  }

  Widget _buildDiseasePie() {
    final disease = results['diseaseStatus'] == 'Detected' ? 70.0 : 10.0;
    return PieChart(
      PieChartData(
        sections: [
          PieChartSectionData(
            value: disease,
            color: AppColors.error,
            title: 'Disease',
            radius: 60,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          PieChartSectionData(
            value: 100 - disease,
            color: AppColors.success,
            title: 'Healthy',
            radius: 60,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
        sectionsSpace: 2,
        centerSpaceRadius: 30,
      ),
    );
  }

  Widget _buildRecommendations(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(isDark),
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.lightShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Treatment Suggestions',
              style: AppTextStyles.h5(isDark)
                  .copyWith(color: AppColors.primary)),
          const SizedBox(height: 8),
          ...(results['recommendations'] as List<String>)
              .map((r) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.local_florist,
                    color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(r,
                        style: AppTextStyles.bodySmall(isDark))),
              ],
            ),
          ))
              .toList(),
        ],
      ),
    );
  }
}