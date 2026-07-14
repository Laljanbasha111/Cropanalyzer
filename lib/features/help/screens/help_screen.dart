import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({Key? key}) : super(key: key);

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _appVersion = 'Loading...';
  final Map<String, List<Map<String, String>>> _faqData = {
    'General': [
      {'q': 'What is health score?', 'a': 'Health score represents the overall condition of your crop based on AI analysis. A higher score means healthier crops.'},
      {'q': 'How to improve accuracy?', 'a': 'Ensure clear, well-lit images of crops and consistent scanning conditions for better accuracy.'},
    ],
    'Analysis': [
      {'q': 'How to analyze a crop?', 'a': 'Tap the camera icon on the home screen, capture or upload a crop image, and wait for AI analysis results.'},
      {'q': 'How accurate is the analysis?', 'a': 'Crop Analyzer uses advanced AI models with over 90% accuracy for supported crops.'},
      {'q': 'What crops are supported?', 'a': 'Currently supports wheat, rice, corn, soybean, cotton, and more crops are being added regularly.'},
    ],
    'Weather': [
      {'q': 'How to read weather forecast?', 'a': 'Go to the Weather section to view temperature, humidity, rainfall, and forecast for your location.'},
    ],
    'Reports': [
      {'q': 'How to generate reports?', 'a': 'After analysis, tap “Generate Report” to create a detailed PDF or text report.'},
      {'q': 'How to export data?', 'a': 'Reports can be exported as PDF, CSV, or JSON from the Reports section.'},
    ],
    'Account': [
      {'q': 'How to change password?', 'a': 'Go to Account > Change Password and follow the instructions.'},
      {'q': 'How to delete account?', 'a': 'Navigate to Account > Delete Account to permanently remove your data.'},
    ],
  };

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    setState(() => _appVersion = '${info.version} (${info.buildNumber})');
  }

  void _searchHelp(String query) {
    setState(() => _searchQuery = query.toLowerCase());
  }

  Future<void> _openEmail() async {
    final uri = Uri(scheme: 'mailto', path: 'support@cropanalyzer.com', query: 'subject=Crop Analyzer Support');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _openPhone() async {
    final uri = Uri(scheme: 'tel', path: '+18001234567');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _openChat() async {
    final uri = Uri.parse('https://cropanalyzer.com/support/chat');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildCategoryCard(IconData icon, String title, Color color, String description) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ExpansionTile(
        title: Text(question, style: const TextStyle(fontWeight: FontWeight.w600)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(answer, style: const TextStyle(color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  Widget _buildContactOption(IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredFaq = _faqData.map((category, items) {
      final filtered = items.where((item) {
        final q = item['q']!.toLowerCase();
        final a = item['a']!.toLowerCase();
        return q.contains(_searchQuery) || a.contains(_searchQuery);
      }).toList();
      return MapEntry(category, filtered);
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              onChanged: _searchHelp,
              decoration: InputDecoration(
                hintText: 'Search help topics...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Help Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildCategoryCard(Icons.play_circle_fill, 'Getting Started', Colors.green, 'Learn how to use Crop Analyzer effectively.'),
            _buildCategoryCard(Icons.agriculture, 'Crop Analysis', Colors.orange, 'Understand how to analyze crops and interpret results.'),
            _buildCategoryCard(Icons.cloud, 'Weather Features', Colors.blue, 'Access weather forecasts and insights for your crops.'),
            _buildCategoryCard(Icons.insert_drive_file, 'Reports & History', Colors.purple, 'Generate, view, and export crop reports.'),
            _buildCategoryCard(Icons.settings, 'Account & Settings', Colors.teal, 'Manage your account and preferences.'),
            _buildCategoryCard(Icons.bug_report, 'Troubleshooting', Colors.red, 'Fix common issues and errors.'),
            _buildCategoryCard(Icons.lock, 'Privacy & Security', Colors.indigo, 'Learn how your data is protected.'),
            const SizedBox(height: 16),
            const Text('Frequently Asked Questions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...filteredFaq.entries.expand((entry) {
              if (entry.value.isEmpty) return [];
              return [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(entry.key, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                ),
                ...entry.value.map((item) => _buildFaqItem(item['q']!, item['a']!)),
              ];
            }),
            const SizedBox(height: 16),
            const Text('Contact Support', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildContactOption(Icons.email, 'Email Support', 'support@cropanalyzer.com', Colors.blue, _openEmail),
            _buildContactOption(Icons.phone, 'Phone Support', '+1 800 123 4567', Colors.green, _openPhone),
            _buildContactOption(Icons.chat, 'Live Chat', 'Chat with our support team', Colors.orange, _openChat),
            _buildContactOption(Icons.feedback, 'Submit Feedback', 'Share your experience or suggestions', Colors.purple, () => _openUrl('https://cropanalyzer.com/feedback')),
            _buildContactOption(Icons.bug_report, 'Report a Bug', 'Found an issue? Let us know.', Colors.red, () => _openUrl('https://cropanalyzer.com/report-bug')),
            _buildContactOption(Icons.lightbulb, 'Feature Request', 'Suggest a new feature', Colors.teal, () => _openUrl('https://cropanalyzer.com/feature-request')),
            const SizedBox(height: 16),
            const Text('Tutorial Videos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildContactOption(Icons.play_circle_fill, 'Getting Started', 'Watch how to use Crop Analyzer', Colors.green, () => _openUrl('https://cropanalyzer.com/tutorials/getting-started')),
            _buildContactOption(Icons.play_circle_fill, 'How to Analyze Crops', 'Step-by-step crop analysis guide', Colors.orange, () => _openUrl('https://cropanalyzer.com/tutorials/analyze-crops')),
            _buildContactOption(Icons.play_circle_fill, 'Understanding Results', 'Learn how to interpret analysis results', Colors.blue, () => _openUrl('https://cropanalyzer.com/tutorials/results')),
            _buildContactOption(Icons.play_circle_fill, 'Using Weather Features', 'Explore weather insights', Colors.purple, () => _openUrl('https://cropanalyzer.com/tutorials/weather')),
            _buildContactOption(Icons.play_circle_fill, 'Generating Reports', 'Create and export reports', Colors.teal, () => _openUrl('https://cropanalyzer.com/tutorials/reports')),
            const SizedBox(height: 16),
            const Text('User Guides & Resources', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildContactOption(Icons.menu_book, 'Complete User Manual', 'Detailed documentation', Colors.green, () => _openUrl('https://cropanalyzer.com/user-manual')),
            _buildContactOption(Icons.flash_on, 'Quick Start Guide', 'Get started quickly', Colors.orange, () => _openUrl('https://cropanalyzer.com/quick-start')),
            _buildContactOption(Icons.video_library, 'Video Tutorials', 'Watch all tutorials', Colors.blue, () => _openUrl('https://cropanalyzer.com/tutorials')),
            _buildContactOption(Icons.article, 'Blog Articles', 'Read latest updates', Colors.purple, () => _openUrl('https://cropanalyzer.com/blog')),
            _buildContactOption(Icons.forum, 'Community Forum', 'Join discussions', Colors.teal, () => _openUrl('https://cropanalyzer.com/forum')),
            const SizedBox(height: 24),
            Center(
              child: Text('Crop Analyzer v$_appVersion', style: const TextStyle(color: Colors.grey)),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}