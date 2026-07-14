import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';

/// Analysis History Screen for Crop Analyzer app.
/// Displays all saved analyses with search, sort, and delete functionality.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;
  bool _isError = false;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _filteredHistory = [];
  String _searchQuery = '';
  String _sortOption = 'Newest first';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  /// Fetches analysis history from Firestore for the current user.
  Future<void> _fetchHistory() async {
    setState(() {
      _isLoading = true;
      _isError = false;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in.');

      Query query = _firestore
          .collection('analysis_history')
          .where('userId', isEqualTo: user.uid);

      if (_sortOption == 'Newest first') {
        query = query.orderBy('timestamp', descending: true);
      } else if (_sortOption == 'Oldest first') {
        query = query.orderBy('timestamp', descending: false);
      }

      final snapshot = await query.get();
      final data = snapshot.docs.map((doc) {
        final d = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'imagePath': d['imagePath'],
          'health': d['health'],
          'confidence': d['confidence'],
          'summary': d['summary'],
          'timestamp': (d['timestamp'] as Timestamp?)?.toDate(),
          'quadrat': d['quadrat'],
        };
      }).toList();

      setState(() {
        _history = data;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isError = true;
        _isLoading = false;
      });
    }
  }

  /// Applies search and sort filters to the history list.
  void _applyFilters() {
    List<Map<String, dynamic>> filtered = List.from(_history);

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((item) {
        final health = (item['health'] ?? '').toString().toLowerCase();
        final date = item['timestamp'] != null
            ? DateFormat('MMM d, yyyy').format(item['timestamp'])
            : '';
        return health.contains(_searchQuery.toLowerCase()) ||
            date.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    if (_sortOption == 'Health status') {
      filtered.sort((a, b) =>
          (a['health'] ?? '').toString().compareTo((b['health'] ?? '').toString()));
    }

    setState(() {
      _filteredHistory = filtered;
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

  /// Deletes an analysis record from Firestore.
  Future<void> _deleteHistoryItem(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Analysis'),
        content: const Text('Are you sure you want to delete this analysis record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('analysis_history').doc(id).delete();
        setState(() {
          _history.removeWhere((item) => item['id'] == id);
          _applyFilters();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Analysis deleted successfully.'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete analysis: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  /// Navigates to result screen with selected analysis data.
  void _openAnalysis(Map<String, dynamic> item) {
    context.go('/result', extra: {
      'imagePath': item['imagePath'],
      'quadrat': item['quadrat'],
      'analysis': {
        'health': item['health'],
        'confidence': item['confidence'],
        'summary': item['summary'],
      },
    });
  }

  /// Builds a single history list item.
  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final health = item['health'] ?? 'Unknown';
    final confidence = ((item['confidence'] ?? 0.0) * 100).toStringAsFixed(1);
    final summary = (item['summary'] ?? '').toString();
    final timestamp = item['timestamp'] != null
        ? DateFormat('MMM d, yyyy \'at\' h:mm a').format(item['timestamp'])
        : 'Unknown date';
    final healthColor = _getHealthColor(health);

    return Dismissible(
      key: Key(item['id']),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.redAccent,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        await _deleteHistoryItem(item['id']);
        return false;
      },
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 3,
        margin: const EdgeInsets.only(bottom: 16),
        child: ListTile(
          onTap: () => _openAnalysis(item),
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
            health,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: healthColor,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confidence: $confidence%',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                summary.length > 60 ? '${summary.substring(0, 60)}...' : summary,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                timestamp,
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black54),
            onPressed: () async {
              final selected = await showMenu<String>(
                context: context,
                position: const RelativeRect.fromLTRB(200, 200, 0, 0),
                items: [
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              );
              if (selected == 'delete') {
                _deleteHistoryItem(item['id']);
              }
            },
          ),
        ),
      ),
    );
  }

  /// Builds the search bar and sort dropdown.
  Widget _buildSearchAndSort() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by health or date...',
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _applyFilters();
                });
              },
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<String>(
            value: _sortOption,
            underline: const SizedBox(),
            icon: const Icon(Icons.sort, color: AppColors.primary),
            items: const [
              DropdownMenuItem(value: 'Newest first', child: Text('Newest')),
              DropdownMenuItem(value: 'Oldest first', child: Text('Oldest')),
              DropdownMenuItem(value: 'Health status', child: Text('Health')),
            ],
            onChanged: (value) {
              setState(() {
                _sortOption = value ?? 'Newest first';
              });
              _fetchHistory();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(false),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Analysis History'),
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
          'Failed to load history.\nPlease try again later.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 16),
        ),
      )
          : RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _fetchHistory,
        child: _filteredHistory.isEmpty
            ? const Center(
          child: Text(
            'No analysis history found.',
            style: TextStyle(color: Colors.black54, fontSize: 16),
          ),
        )
            : ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildSearchAndSort(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: _filteredHistory
                    .map((item) => _buildHistoryItem(item))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}