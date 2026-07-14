import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/profile_provider.dart';
import '../screens/edit_profile_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({Key? key}) : super(key: key);

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _emailNotifications = true;
  bool _pushNotifications = true;
  bool _smsAlerts = false;
  String _language = 'English';
  File? _profileImage;

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Photo Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) {
      final picked = await picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        setState(() => _profileImage = File(picked.path));
        Provider.of<ProfileProvider>(context, listen: false)
            .updateProfilePhoto(File(picked.path));
      }
    }
  }

  void _showChangePasswordDialog() {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
            TextField(
              controller: newController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
            ),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm Password'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (newController.text == confirmController.text) {
                Provider.of<AuthProvider>(context, listen: false)
                    .changePassword(oldController.text, newController.text);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password changed successfully')),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Passwords do not match')),
                );
              }
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
            'This action is irreversible. Are you sure you want to permanently delete your account?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Provider.of<AuthProvider>(context, listen: false).deleteAccount();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM d, yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final user = profileProvider.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Account'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => profileProvider.loadUserProfile(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF81C784), Color(0xFF388E3C)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundImage: _profileImage != null
                              ? FileImage(_profileImage!)
                              : (user?.photoUrl != null
                              ? NetworkImage(user!.photoUrl!)
                              : const AssetImage('assets/images/default_avatar.png'))
                          as ImageProvider,
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: InkWell(
                            onTap: _pickProfileImage,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt, size: 20, color: Colors.green),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.name ?? 'User Name',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      user?.email ?? 'user@example.com',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    if (user?.phone != null)
                      Text(
                        user!.phone!,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'Member since ${_formatDate(user?.createdAt ?? DateTime.now())}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStatCard('Analyses', user?.analysesCount ?? 0),
                        const SizedBox(width: 16),
                        _buildStatCard('Reports', user?.reportsCount ?? 0),
                      ],
                    ),
                  ],
                ),
              ),
              _buildSectionCard(
                title: 'Account Information',
                children: [
                  _buildInfoTile(Icons.person, 'Full Name', user?.name ?? 'N/A'),
                  _buildInfoTile(Icons.email, 'Email', user?.email ?? 'N/A',
                      trailing: user?.isEmailVerified == true
                          ? const Icon(Icons.verified, color: Colors.green)
                          : TextButton(
                        onPressed: () => profileProvider.verifyEmail(),
                        child: const Text('Verify'),
                      )),
                  _buildInfoTile(Icons.phone, 'Phone', user?.phone ?? 'N/A',
                      trailing: user?.isPhoneVerified == true
                          ? const Icon(Icons.verified, color: Colors.green)
                          : TextButton(
                        onPressed: () => profileProvider.verifyPhone(),
                        child: const Text('Verify'),
                      )),
                  _buildInfoTile(Icons.location_on, 'Location', user?.location ?? 'N/A'),
                  _buildInfoTile(Icons.landscape, 'Farm Size', '${user?.farmSize ?? 'N/A'} acres'),
                  _buildInfoTile(Icons.agriculture, 'Crop Types',
                      (user?.cropTypes ?? []).join(', ')),
                ],
              ),
              _buildSectionCard(
                title: 'Account Settings',
                children: [
                  _buildSettingTile(Icons.lock, 'Change Password', onTap: _showChangePasswordDialog),
                  _buildSwitchTile(Icons.email, 'Email Notifications', _emailNotifications,
                          (v) => setState(() => _emailNotifications = v)),
                  _buildSwitchTile(Icons.notifications, 'Push Notifications', _pushNotifications,
                          (v) => setState(() => _pushNotifications = v)),
                  _buildSwitchTile(Icons.sms, 'SMS Alerts', _smsAlerts,
                          (v) => setState(() => _smsAlerts = v)),
                  _buildDropdownTile(Icons.language, 'Language', _language, ['English', 'Hindi', 'Spanish'],
                          (v) => setState(() => _language = v!)),
                  _buildSettingTile(Icons.privacy_tip, 'Privacy Settings', onTap: () {}),
                ],
              ),
              _buildSectionCard(
                title: 'Account Actions',
                children: [
                  _buildActionButton(Icons.edit, 'Edit Profile', Colors.blue, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                    );
                  }),
                  if (user?.isEmailVerified == false)
                    _buildActionButton(Icons.verified, 'Verify Email', Colors.orange,
                            () => profileProvider.verifyEmail()),
                  if (user?.isPhoneVerified == false)
                    _buildActionButton(Icons.phone_android, 'Verify Phone', Colors.orange,
                            () => profileProvider.verifyPhone()),
                  _buildActionButton(Icons.delete_forever, 'Delete Account', Colors.red,
                      _showDeleteAccountDialog),
                  _buildActionButton(Icons.logout, 'Logout', Colors.grey, _showLogoutDialog),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, int value) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Card(
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value, {Widget? trailing}) {
    return ListTile(
      leading: Icon(icon, color: Colors.green),
      title: Text(label),
      subtitle: Text(value),
      trailing: trailing,
    );
  }

  Widget _buildSettingTile(IconData icon, String label, {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: Colors.green),
      title: Text(label),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile(
      IconData icon, String label, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      secondary: Icon(icon, color: Colors.green),
      title: Text(label),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildDropdownTile(IconData icon, String label, String value,
      List<String> options, ValueChanged<String?> onChanged) {
    return ListTile(
      leading: Icon(icon, color: Colors.green),
      title: Text(label),
      trailing: DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        items: options.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildActionButton(
      IconData icon, String label, Color color, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}