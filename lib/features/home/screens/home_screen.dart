import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/weather_provider.dart';
import '../../../core/providers/history_provider.dart';
import '../../analysis/screens/analysis_screen.dart';
import '../../reports/screens/reports_screen.dart';
import '../../weather/screens/weather_screen.dart';
import '../../profile/screens/account_screen.dart';
import '../../profile/screens/settings_screen.dart';
import '../../help/screens/help_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    await Provider.of<WeatherProvider>(context, listen: false).fetchCurrentWeather();
    await Provider.of<HistoryProvider>(context, listen: false).loadReports();
    setState(() => _isLoading = false);
  }

  Future<void> _refreshData() async {
    await _loadDashboardData();
  }

  Future<void> _takePicture() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (picked != null && mounted) {
      _navigateToAnalysis(File(picked.path));
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null && mounted) {
      _navigateToAnalysis(File(picked.path));
    }
  }

  void _navigateToAnalysis(File image) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AnalysisScreen(imageFile: image)),
    );
  }

  void _navigateToWeather() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const WeatherScreen()));
  }

  void _navigateToReports() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
  }

  void _navigateToProfile() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountScreen()));
  }

  void _onBottomNavTap(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        break;
      case 1:
        _takePicture();
        break;
      case 2:
        _navigateToWeather();
        break;
      case 3:
        _navigateToProfile();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final weatherProvider = Provider.of<WeatherProvider>(context);
    final historyProvider = Provider.of<HistoryProvider>(context);
    final user = authProvider.user;
    final weather = weatherProvider.currentWeather;
    final reports = historyProvider.reports.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/app_logo.png', height: 32),
            const SizedBox(width: 8),
            const Text('Crop Analyzer'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: _navigateToProfile,
          ),
        ],
      ),
      drawer: _buildDrawer(user),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeBanner(user?.name ?? 'Farmer'),
              _buildQuickActions(),
              _buildWeatherWidget(weatherProvider),
              _buildStatisticsSection(historyProvider),
              _buildRecentAnalysesSection(reports),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _takePicture,
        backgroundColor: Colors.green,
        child: const Icon(Icons.camera_alt),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onBottomNavTap,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.camera_alt), label: 'Analyze'),
          BottomNavigationBarItem(icon: Icon(Icons.cloud), label: 'Weather'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildDrawer(user) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF81C784), Color(0xFF388E3C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            accountName: Text(user?.name ?? 'Farmer'),
            accountEmail: Text(user?.email ?? 'user@example.com'),
            currentAccountPicture: const CircleAvatar(
              backgroundImage: AssetImage('assets/images/default_avatar.png'),
            ),
          ),
          _buildDrawerItem(Icons.home, 'Home', () => Navigator.pop(context)),
          _buildDrawerItem(Icons.camera_alt, 'Analyze Crop', _takePicture),
          _buildDrawerItem(Icons.cloud, 'Weather', _navigateToWeather),
          _buildDrawerItem(Icons.insert_drive_file, 'Reports', _navigateToReports),
          _buildDrawerItem(Icons.history, 'History', _navigateToReports),
          _buildDrawerItem(Icons.settings, 'Settings', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
          }),
          _buildDrawerItem(Icons.help_outline, 'Help & Support', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()));
          }),
          const Divider(),
          _buildDrawerItem(Icons.logout, 'Logout', () {
            Provider.of<AuthProvider>(context, listen: false).logout();
          }),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.green),
      title: Text(title),
      onTap: onTap,
    );
  }

  Widget _buildWelcomeBanner(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF81C784), Color(0xFF388E3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Welcome, $name!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          const Text('Monitor your crops and stay updated.',
              style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        children: [
          _buildActionCard(Icons.camera_alt, 'Analyze Crop', Colors.green, _takePicture),
          _buildActionCard(Icons.photo_library, 'Upload Image', Colors.orange, _pickImage),
          _buildActionCard(Icons.cloud, 'Weather Forecast', Colors.blue, _navigateToWeather),
          _buildActionCard(Icons.insert_drive_file, 'Reports', Colors.purple, _navigateToReports),
        ],
      ),
    );
  }

  Widget _buildActionCard(IconData icon, String title, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherWidget(WeatherProvider weatherProvider) {
    final weather = weatherProvider.currentWeather;
    if (weather == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: InkWell(
          onTap: _navigateToWeather,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('Tap to view weather forecast',
                  style: TextStyle(color: Colors.blue)),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: _navigateToWeather,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF64B5F6), Color(0xFF1976D2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.cloud, color: Colors.white, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${weather.temperature}°C',
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text(weather.condition,
                        style: const TextStyle(color: Colors.white70)),
                    Text(weather.location,
                        style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticsSection(HistoryProvider historyProvider) {
    final total = historyProvider.reports.length;
    final healthy = total == 0
        ? 0
        : (historyProvider.reports.where((r) => r.healthScore >= 80).length / total * 100).toInt();
    final diseases = historyProvider.reports
        .expand((r) => r.detections ?? [])
        .length;
    final reports = total;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildStatCard('Total Analyses', total, Colors.green)),
              Expanded(child: _buildStatCard('Healthy Crops', '$healthy%', Colors.blue)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildStatCard('Diseases Detected', diseases, Colors.red)),
              Expanded(child: _buildStatCard('Reports Generated', reports, Colors.purple)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, dynamic value, Color color) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('$value',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAnalysesSection(List reports) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Analyses',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: _navigateToReports,
                child: const Text('View All'),
              ),
            ],
          ),
          if (reports.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No recent analyses found.'),
              ),
            )
          else
            Column(
              children: reports.map((r) {
                final date = DateFormat('MMM d, yyyy').format(r.date ?? DateTime.now());
                final color = r.healthScore >= 80
                    ? Colors.green
                    : r.healthScore >= 50
                    ? Colors.orange
                    : Colors.red;
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withOpacity(0.2),
                      child: Icon(Icons.agriculture, color: color),
                    ),
                    title: Text(r.cropType),
                    subtitle: Text(date),
                    trailing: Text('${r.healthScore.toInt()}%',
                        style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                    onTap: _navigateToReports,
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}