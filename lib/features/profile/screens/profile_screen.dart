import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';

/// Profile Screen for Crop Analyzer app.
/// Displays user information, allows editing profile details,
/// shows analysis statistics, and provides settings and logout options.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;

  String? _userId;
  String? _name;
  String? _email;
  String? _phone;
  String? _photoUrl;
  DateTime? _memberSince;

  int _totalAnalyses = 0;
  int _healthyCount = 0;
  int _moderateCount = 0;
  int _poorCount = 0;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  /// Fetches user profile and statistics from Firestore.
  Future<void> _fetchUserProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in.');
      _userId = user.uid;
      _email = user.email;

      final userDoc = await _firestore.collection('users').doc(_userId).get();
      if (userDoc.exists) {
        final data = userDoc.data()!;
        _name = data['name'] ?? '';
        _phone = data['phone'] ?? '';
        _photoUrl = data['photoUrl'];
        _memberSince = (data['createdAt'] as Timestamp?)?.toDate();
      } else {
        _name = user.displayName ?? '';
        _photoUrl = user.photoURL;
        _memberSince = user.metadata.creationTime;
      }

      await _fetchUserStats();

      if (mounted) {
        setState(() {
          _isLoading = false;
          _nameController.text = _name ?? '';
          _phoneController.text = _phone ?? '';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load profile: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  /// Fetches analysis statistics from Firestore.
  Future<void> _fetchUserStats() async {
    if (_userId == null) return;
    final snapshot = await _firestore
        .collection('analysis_history')
        .where('userId', isEqualTo: _userId)
        .get();

    int total = snapshot.docs.length;
    int healthy = 0;
    int moderate = 0;
    int poor = 0;

    for (var doc in snapshot.docs) {
      final health = (doc['health'] ?? '').toString().toLowerCase();
      if (health == 'healthy') healthy++;
      if (health == 'moderate') moderate++;
      if (health == 'poor') poor++;
    }

    _totalAnalyses = total;
    _healthyCount = healthy;
    _moderateCount = moderate;
    _poorCount = poor;
  }

  /// Picks a new profile image from gallery or camera.
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (pickedFile == null) return;

      final file = File(pickedFile.path);
      setState(() => _isSaving = true);

      final ref = _storage.ref().child('profile_pictures/$_userId.jpg');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      await _firestore.collection('users').doc(_userId).update({'photoUrl': url});
      setState(() {
        _photoUrl = url;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile picture: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// Saves updated name and phone number to Firestore.
  Future<void> _saveProfile() async {
    if (_userId == null) return;
    setState(() => _isSaving = true);
    try {
      await _firestore.collection('users').doc(_userId).set({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'photoUrl': _photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() {
        _name = _nameController.text.trim();
        _phone = _phoneController.text.trim();
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save profile: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// Logs out the user with confirmation.
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _auth.signOut();
      if (mounted) context.go('/login');
    }
  }

  /// Builds the user statistics section.
  Widget _buildStatsCard(String label, int value, Color color, IconData icon) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the settings list.
  Widget _buildSettingsList() {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.edit, color: AppColors.primary),
          title: const Text('Edit Profile'),
          onTap: _showEditProfileDialog,
        ),
        ListTile(
          leading: const Icon(Icons.lock, color: AppColors.primary),
          title: const Text('Change Password'),
          onTap: () => context.go('/change-password'),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.notifications, color: AppColors.primary),
          title: const Text('Notifications'),
          value: _notificationsEnabled,
          onChanged: (val) => setState(() => _notificationsEnabled = val),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode, color: AppColors.primary),
          title: const Text('Dark Mode'),
          value: _darkModeEnabled,
          onChanged: (val) => setState(() => _darkModeEnabled = val),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline, color: AppColors.primary),
          title: const Text('About App'),
          onTap: () => _showInfoDialog('About App', 'Crop Analyzer helps farmers analyze crop health using AI.'),
        ),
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
          leading: const Icon(Icons.logout, color: Colors.redAccent),
          title: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
          onTap: _logout,
        ),
      ],
    );
  }

  /// Shows edit profile dialog.
  void _showEditProfileDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Edit Profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSaving ? null : () {
                  Navigator.pop(context);
                  _saveProfile();
                },
                child: Text(
                  _isSaving ? 'Saving...' : 'Save Changes',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// Shows informational dialogs for About, Privacy, Terms.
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text('Profile'),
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
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 55,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage:
                  _photoUrl != null ? NetworkImage(_photoUrl!) : null,
                  child: _photoUrl == null
                      ? const Icon(Icons.person, size: 60, color: Colors.grey)
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 4,
                  child: InkWell(
                    onTap: _isSaving ? null : _pickImage,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.edit, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _name ?? 'User',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _email ?? '',
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 4),
            if (_phone != null && _phone!.isNotEmpty)
              Text(
                _phone!,
                style: const TextStyle(color: Colors.black54),
              ),
            const SizedBox(height: 4),
            if (_memberSince != null)
              Text(
                'Member since ${DateFormat('MMM yyyy').format(_memberSince!)}',
                style: const TextStyle(color: Colors.black45, fontSize: 13),
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                _buildStatsCard('Total', _totalAnalyses, AppColors.primary, Icons.analytics),
                _buildStatsCard('Healthy', _healthyCount, Colors.green, Icons.eco),
                _buildStatsCard('Moderate', _moderateCount, Colors.orangeAccent, Icons.warning),
                _buildStatsCard('Poor', _poorCount, Colors.redAccent, Icons.error),
              ],
            ),
            const SizedBox(height: 24),
            _buildSettingsList(),
          ],
        ),
      ),
    );
  }
}-