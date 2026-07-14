import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../app/theme/app_colors.dart';

/// Comparison Screen for Crop Analyzer app.
/// Allows users to select multiple saved analyses (2–4) and compare them side by side.
/// Displays images, health status, confidence, summary, and timestamps.
class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;
  bool _isError = false;
  bool _isComparing = false;
  List<Map<String, dynamic>> _analyses = [];
  final List<String> _selectedIds = [];

  @override
  void initState() {
    super.initState();
    _fetchAnalysisHistory();
  }

  /// Fetches saved analyses from Firestore for the current user.
  Future<void> _fetchAnalysisHistory() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in.');

      final snapshot = await _firestore
          .collection('analysis_history')
          .where('userId', isEqualTo: user.uid)
          .orderBy('timestamp', descending: true)
          .get();

      final data = snapshot.docs.map((doc) {
        final d = doc.data();
        return {
          'id': doc.id,
          'imagePath': d['imagePath'],
          'health': d['health'],
          'confidence': d['confidence'],
          'summary': d['summary'],
          'timestamp': (d['timestamp'] as Timestamp?)?.toDate(),
        };
      }).toList();

      if (mounted) {
        setState(() {
          _analyses = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _isLoading = false;
        });
      }
    }
  }

  /// Toggles selection of an analysis item.
  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        if (_selectedIds.length < 4) {
          _selectedIds.add(id);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You can select up to 4 analyses only.'),
              backgroundColor: Colors.orangeAccent,
            ),
          );
        }
      }
    });
  }

  /// Returns color based on crop health.
  Color _getHealthColor(String health) {
    switch (health.toLowerCase()) {
      case 'healthy':
        return Colors.green;
      case 'moderate':
        return Colors.orangeAccent;
      case 'poor':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  /// Builds list view of saved analyses with checkboxes.
  Widget _buildListView() {
    if (_analyses.isEmpty) {
      return const Center(
        child: Text(
          'No saved analyses found.\nPerform an analysis to compare results.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _analyses.length,
      itemBuilder: (context, index) {
        final item = _analyses[index];
        final bool isSelected = _selectedIds.contains(item['id']);
        final Color healthColor = _getHealthColor(item['health'] ?? 'Unknown');
        final DateTime? timestamp = item['timestamp'];

        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item['imagePath'] != null
                  ? Image.file(
                File(item['imagePath']),
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                ),
              )
                  : Container(
                width: 60,
                height: 60,
                color: Colors.grey.shade300,
                child: const Icon(Icons.image_not_supported, color: Colors.grey),
              ),
            ),
            title: Text(
              item['health'] ?? 'Unknown',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: healthColor,
              ),
            ),
            subtitle: Text(
              'Confidence: ${(item['confidence'] ?? 0.0 * 100).toStringAsFixed(1)}%\n'
                  '${timestamp != null ? timestamp.toLocal().toString().split('.')[0] : ''}',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            trailing: Checkbox(
              value: isSelected,
              activeColor: AppColors.primary,
              onChanged: (_) => _toggleSelection(item['id']),
            ),
            onTap: () => _toggleSelection(item['id']),
          ),
        );
      },
    );
  }

  /// Builds comparison view for selected analyses.
  Widget _buildComparisonView() {
    final selectedItems = _analyses
        .where((item) => _selectedIds.contains(item['id']))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: selectedItems.map((item) {
              final Color healthColor = _getHealthColor(item['health'] ?? 'Unknown');
              final double confidence = (item['confidence'] ?? 0.0) * 100;
              final DateTime? timestamp = item['timestamp'];
              return Container(
                width: MediaQuery.of(context).size.width /
                    (selectedItems.length <= 2 ? 2 : 2.2) -
                    20,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                      child: item['imagePath'] != null
                          ? Image.file(
                        File(item['imagePath']),
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                              height: 120,
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.broken_image,
                                  color: Colors.grey),
                            ),
                      )
                          : Container(
                        height: 120,
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.image_not_supported,
                            color: Colors.grey),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['health'] ?? 'Unknown',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: healthColor,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: confidence / 100,
                            color: AppColors.primary,
                            backgroundColor: Colors.grey.shade300,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Confidence: ${confidence.toStringAsFixed(1)}%',
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black54),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item['summary'] ?? 'No summary available.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            timestamp != null
                                ? 'Date: ${timestamp.toLocal().toString().split('.')[0]}'
                                : '',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black45),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              label: const Text(
                'Back to List',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              onPressed: () {
                setState(() => _isComparing = false);
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int selectedCount = _selectedIds.length;

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(false),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Compare Analysis'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 3,
        ),
      )
          : _isError
          ? const Center(
        child: Text(
          'Failed to load analysis history.\nPlease try again later.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 16),
        ),
      )
          : _isComparing
          ? _buildComparisonView()
          : Column(
        children: [
          if (_analyses.isNotEmpty)
            Container(
              width: double.infinity,
              color: Colors.grey.shade100,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              child: Text(
                '$selectedCount of 4 selected',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          Expanded(child: _buildListView()),
          if (_analyses.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedCount >= 2
                        ? AppColors.primary
                        : Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.compare, color: Colors.white),
                  label: const Text(
                    'Compare',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  onPressed: selectedCount >= 2
                      ? () => setState(() => _isComparing = true)
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}