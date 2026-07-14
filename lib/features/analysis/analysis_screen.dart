import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/providers/analysis_provider.dart';
import '../../reports/screens/reports_screen.dart';
import '../../history/screens/history_screen.dart';

class AnalysisScreen extends StatefulWidget {
  final File imageFile;
  const AnalysisScreen({Key? key, required this.imageFile}) : super(key: key);

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  bool _isAnalyzing = false;
  double _progress = 0.0;
  Map<String, dynamic>? _analysisResult;

  @override
  void initState() {
    super.initState();
    _analyzeImage();
  }

  Future<void> _analyzeImage() async {
    setState(() {
      _isAnalyzing = true;
      _progress = 0.1;
    });

    final provider = Provider.of<AnalysisProvider>(context, listen: false);
    try {
      final result = await provider.analyzeCropImage(widget.imageFile, onProgress: (p) {
        setState(() => _progress = p);
      });
      setState(() {
        _analysisResult = result;
        _isAnalyzing = false;
        _progress = 1.0;
      });
    } catch (e) {
      setState(() => _isAnalyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Analysis failed: $e')),
      );
    }
  }

  Future<void> _retakeImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (picked != null && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AnalysisScreen(imageFile: File(picked.path))),
      );
    }
  }

  Future<void> _saveReport() async {
    final provider = Provider.of<AnalysisProvider>(context, listen: false);
    await provider.saveAnalysisReport(_analysisResult);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report saved successfully')),
    );
  }

  Future<void> _shareResults() async {
    final provider = Provider.of<AnalysisProvider>(context, listen: false);
    await provider.shareAnalysisResults(_analysisResult);
  }

  Future<void> _generatePdfReport() async {
    final provider = Provider.of<AnalysisProvider>(context, listen: false);
    await provider.generatePdfReport(_analysisResult);
  }

  Color _getHealthColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  Widget _buildResultCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(value),
      ),
    );
  }

  Widget _buildRecommendationCard(String title, String description, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(description, style: const TextStyle(color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _analysisResult;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crop Analysis'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _analyzeImage),
          IconButton(icon: const Icon(Icons.camera_alt), onPressed: _retakeImage),
        ],
      ),
      body: _isAnalyzing
          ? _buildAnalyzingView()
          : result == null
          ? const Center(child: Text('No analysis data available'))
          : _buildResultView(result),
    );
  }

  Widget _buildAnalyzingView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.file(widget.imageFile, height: 200, fit: BoxFit.cover),
            const SizedBox(height: 24),
            const Text('Analyzing crop image...', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            CircularProgressIndicator(value: _progress, color: Colors.green),
            const SizedBox(height: 8),
            Text('${(_progress * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildResultView(Map<String, dynamic> result) {
    final cropType = result['cropType'] ?? 'Unknown';
    final healthScore = (result['healthScore'] ?? 0).toDouble();
    final diseases = result['diseases'] ?? [];
    final recommendations = result['recommendations'] ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _showImagePreview(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(widget.imageFile, height: 220, width: double.infinity, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 120,
                      width: 120,
                      child: CircularProgressIndicator(
                        value: healthScore / 100,
                        strokeWidth: 10,
                        color: _getHealthColor(healthScore),
                        backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                    Text('${healthScore.toInt()}%',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: _getHealthColor(healthScore))),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  healthScore >= 80
                      ? 'Healthy Crop'
                      : healthScore >= 50
                      ? 'Moderate Health'
                      : 'Unhealthy Crop',
                  style: TextStyle(
                      color: _getHealthColor(healthScore),
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildResultCard('Crop Type', cropType, Icons.agriculture, Colors.green),
          _buildResultCard('Health Score', '${healthScore.toInt()}%', Icons.favorite, _getHealthColor(healthScore)),
          if (diseases.isNotEmpty)
            ...diseases.map<Widget>((d) {
              final name = d['name'] ?? 'Unknown Disease';
              final severity = d['severity'] ?? 'N/A';
              final area = d['affectedArea'] ?? 0;
              final confidence = d['confidence'] ?? 0;
              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.withOpacity(0.2),
                    child: const Icon(Icons.bug_report, color: Colors.red),
                  ),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Severity: $severity\nAffected Area: $area%\nConfidence: $confidence%'),
                ),
              );
            }),
          const SizedBox(height: 16),
          const Text('Recommendations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (recommendations.isNotEmpty)
            ...recommendations.map<Widget>((r) {
              return _buildRecommendationCard(
                r['title'] ?? 'Recommendation',
                r['description'] ?? '',
                Icons.lightbulb,
                Colors.green,
              );
            }),
          const SizedBox(height: 24),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: _saveReport,
          icon: const Icon(Icons.save),
          label: const Text('Save Report'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _shareResults,
          icon: const Icon(Icons.share),
          label: const Text('Share Results'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _generatePdfReport,
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Generate PDF Report'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _retakeImage,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Analyze Another Image'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
          },
          icon: const Icon(Icons.history),
          label: const Text('View History'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.green,
            minimumSize: const Size(double.infinity, 48),
            side: const BorderSide(color: Colors.green),
          ),
        ),
      ],
    );
  }

  void _showImagePreview() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.file(widget.imageFile, fit: BoxFit.contain),
        ),
      ),
    );
  }
}