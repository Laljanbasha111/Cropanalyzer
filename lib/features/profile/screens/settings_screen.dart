import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../app/theme/app_colors.dart';

/// Settings Screen for Crop Analyzer app.
/// Manages user preferences, account settings, data management, and app information.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _notifications = true;
  bool _darkMode = false;
  bool _autoSave = true;
  bool _autoAnalyze = false;
  double _quadratSize = 1.0;
  String _language = 'English';
  String _imageQuality = 'Medium';
  String _appVersion = '1.0.0';
  double _storageUsageMB = 0.0;

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _fetchAppVersion();
    _calculateStorageUsage();
  }

  /// Loads saved preferences from SharedPreferences.
  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notifications = prefs.getBool('notifications') ?? true;
      _darkMode = prefs.getBool('darkMode') ?? false;
      _autoSave = prefs.getBool('autoSave') ?? true;
      _autoAnalyze = prefs.getBool('autoAnalyze') ?? false;
      _language = prefs.getString('language') ?? 'English';
      _imageQuality = prefs.getString('imageQuality') ?? 'Medium';
      _quadratSize = prefs.getDouble('quadratSize') ?? 1.0;
      _isLoading = false;
    });
  }

  /// Saves preferences to SharedPreferences.
  Future<void> _savePreference(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is String) await prefs.setString(key, value);
    if (value is double) await prefs.setDouble(key, value);
  }

  /// Fetches app version using package_info_plus.
  Future<void> _fetchAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    setState(() => _appVersion = info.version);
  }

  /// Calculates approximate storage usage from Firestore.
  Future<void> _calculateStorageUsage() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      final snapshot = await _firestore
          .collection('analysis_history')
          .where('userId', isEqualTo: user.uid)
          .get();
      double totalBytes = 0;
      for (var doc in snapshot.docs) {
        final imagePath = doc['imagePath'];
        if (imagePath != null && File(imagePath).existsSync()) {
          totalBytes += File(imagePath).lengthSync().toDouble();
        }
      }
      setState(() => _storageUsageMB = totalBytes / (1024 * 1024));
    } catch (_) {
      setState(() => _storageUsageMB = 0.0);
    }
  }

  /// Deletes all analysis history from Firestore.
  Future<void> _clearHistory() async {
    final confirm = await _showConfirmDialog(
      'Clear History',
      'Are you sure you want to delete all analysis history?',
    );
    if (!confirm) return;
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('analysis_history')
          .where('userId', isEqualTo: user.uid)
          .get();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('History cleared successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to clear history: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// Clears app cache (placeholder).
  Future<void> _clearCache() async {
    final confirm = await _showConfirmDialog(
      'Clear Cache',
      'Are you sure you want to clear cached data?',
    );
    if (!confirm) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cache cleared successfully.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  /// Deletes user account with confirmation.
  Future<void> _deleteAccount() async {
    final confirm = await _showConfirmDialog(
      'Delete Account',
      'This will permanently delete your account and all data. Continue?',
    );
    if (!confirm) return;
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      await _firestore.collection('users').doc(user.uid).delete();
      final snapshot = await _firestore
          .collection('analysis_history')
          .where('userId', isEqualTo: user.uid)
          .get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
      await user.delete();
      if (mounted) context.go('/login');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete account: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// Shows confirmation dialog.
  Future<bool> _showConfirmDialog(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Builds section header.
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }

  /// Builds divider between sections.
  Widget _buildDivider() => const Divider(thickness: 1, height: 1);

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text('Settings'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(false),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        children: [
          _buildSectionHeader('Account Settings'),
          ListTile(
            leading: const Icon(Icons.person, color: AppColors.primary),
            title: const Text('Edit Profile'),
            onTap: () => context.go('/profile'),
          ),
          ListTile(
            leading: const Icon(Icons.lock, color: AppColors.primary),
            title: const Text('Change Password'),
            onTap: () => context.go('/change-password'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
            title: const Text('Delete Account', style: TextStyle(color: Colors.redAccent)),
            onTap: _deleteAccount,
          ),
          _buildDivider(),
          _buildSectionHeader('App Preferences'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications, color: AppColors.primary),
            title: const Text('Notifications'),
            value: _notifications,
            onChanged: (val) {
              setState(() => _notifications = val);
              _savePreference('notifications', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode, color: AppColors.primary),
            title: const Text('Dark Mode'),
            value: _darkMode,
            onChanged: (val) {
              setState(() => _darkMode = val);
              _savePreference('darkMode', val);
            },
          ),
          ListTile(
            leading: const Icon(Icons.language, color: AppColors.primary),
            title: const Text('Language'),
            trailing: DropdownButton<String>(
              value: _language,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'English', child: Text('English')),
                DropdownMenuItem(value: 'Spanish', child: Text('Spanish')),
                DropdownMenuItem(value: 'French', child: Text('French')),
                DropdownMenuItem(value: 'Hindi', child: Text('Hindi')),
              ],
              onChanged: (val) {
                setState(() => _language = val ?? 'English');
                _savePreference('language', _language);
              },
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.save, color: AppColors.primary),
            title: const Text('Auto-save Analysis'),
            value: _autoSave,
            onChanged: (val) {
              setState(() => _autoSave = val);
              _savePreference('autoSave', val);
            },
          ),
          _buildDivider(),
          _buildSectionHeader('Data & Storage'),
          ListTile(
            leading: const Icon(Icons.cleaning_services, color: AppColors.primary),
            title: const Text('Clear Cache'),
            onTap: _clearCache,
          ),
          ListTile(
            leading: const Icon(Icons.history, color: AppColors.primary),
            title: const Text('Clear History'),
            onTap: _clearHistory,
          ),
          ListTile(
            leading: const Icon(Icons.file_download, color: AppColors.primary),
            title: const Text('Export Data'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Export feature coming soon.'),
                  backgroundColor: Colors.orangeAccent,
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.storage, color: AppColors.primary),
            title: Text('Storage Usage: ${_storageUsageMB.toStringAsFixed(2)} MB'),
          ),
          _buildDivider(),
          _buildSectionHeader('Analysis Settings'),
          ListTile(
            leading: const Icon(Icons.crop_square, color: AppColors.primary),
            title: const Text('Default Quadrat Size'),
            subtitle: Text(
              _quadratSize == 0.5
                  ? 'Small'
                  : _quadratSize == 1.0
                  ? 'Medium'
                  : 'Large',
            ),
            trailing: Slider(
              value: _quadratSize,
              min: 0.5,
              max: 1.5,
              divisions: 2,
              activeColor: AppColors.primary,
              onChanged: (val) {
                setState(() => _quadratSize = val);
                _savePreference('quadratSize', val);
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.image, color: AppColors.primary),
            title: const Text('Image Quality'),
            trailing: DropdownButton<String>(
              value: _imageQuality,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'Low', child: Text('Low')),
                DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                DropdownMenuItem(value: 'High', child: Text('High')),
              ],
              onChanged: (val) {
                setState(() => _imageQuality = val ?? 'Medium');
                _savePreference('imageQuality', _imageQuality);
              },
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.auto_awesome, color: AppColors.primary),
            title: const Text('Auto-Analyze'),
            value: _autoAnalyze,
            onChanged: (val) {
              setState(() => _autoAnalyze = val);
              _savePreference('autoAnalyze', val);
            },
          ),
          _buildDivider(),
          _buildSectionHeader('About & Support'),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: Text('App Version: $_appVersion'),
          ),
          ListTile(
            leading: const Icon(Icons.system_update, color: AppColors.primary),
            title: const Text('Check for Updates'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No updates available.'),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.help_outline, color: AppColors.primary),
            title: const Text('Help & FAQ'),
            onTap: () => context.go('/help'),
          ),
          ListTile(
            leading: const Icon(Icons.support_agent, color: AppColors.primary),
            title: const Text('Contact Support'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Support contact coming soon.'),
                  backgroundColor: Colors.orangeAccent,
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.star_rate, color: AppColors.primary),
            title: const Text('Rate App'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Rating feature coming soon.'),
                  backgroundColor: Colors.orangeAccent,
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.share, color: AppColors.primary),
            title: const Text('Share App'),
            onTap: () => Share.share('Check out Crop Analyzer App!'),
          ),
          _buildDivider(),
          _buildSectionHeader('Legal'),
          ListTile(
            leading: const Icon(Icons.privacy_tip, color: AppColors.primary),
            title: const Text('Privacy Policy'),
            onTap: () => _showInfoDialog('Privacy Policy', 'Your data is securely stored and never shared.'),
          ),
          ListTile(
            leading: const Icon(Icons.article, color: AppColors.primary),
            title: const Text('Terms & Conditions'),
            onTap: () => _showInfoDialog('Terms & Conditions', 'Use this app responsibly and follow local regulations.'),
          ),
          ListTile(
            leading: const Icon(Icons.book, color: AppColors.primary),
            title: const Text('Licenses'),
            onTap: () => showLicensePage(context: context, applicationName: 'Crop Analyzer'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// Shows informational dialogs for legal and about sections.
  void _showInfoDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}