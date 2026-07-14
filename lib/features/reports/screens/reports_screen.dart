import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/providers/history_provider.dart';
import '../../../core/models/analysis_model.dart';
import 'pdf_preview_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _searchQuery = '';
  String _selectedCrop = 'All';
  String _sortOption = 'Date (Newest)';
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<HistoryProvider>(context, listen: false).loadReports();
    });
  }

  Future<void> _refreshReports() async {
    await Provider.of<HistoryProvider>(context, listen: false).loadReports();
  }

  void _showFilterDialog() async {
    final crops = ['All', 'Wheat', 'Rice', 'Corn', 'Soybean', 'Cotton'];
    String tempCrop = _selectedCrop;
    DateTimeRange? tempRange = _selectedDateRange;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Reports'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: tempCrop,
              items: crops
                  .map((crop) => DropdownMenuItem(value: crop, child: Text(crop)))
                  .toList(),
              onChanged: (value) => tempCrop = value!,
              decoration: const InputDecoration(labelText: 'Crop Type'),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(now.year - 2),
                  lastDate: DateTime(now.year + 1),
                  initialDateRange: tempRange,
                );
                if (picked != null) {
                  setState(() => tempRange = picked);
                }
              },
              icon: const Icon(Icons.date_range),
              label: Text(tempRange == null
                  ? 'Select Date Range'
                  : '${DateFormat('MMM d, yyyy').format(tempRange!.start)} - ${DateFormat('MMM d, yyyy').format(tempRange!.end)}'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _selectedCrop = tempCrop;
                _selectedDateRange = tempRange;
              });
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showSortOptions() async {
    final options = ['Date (Newest)', 'Date (Oldest)', 'Health Score (High)', 'Health Score (Low)'];
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sort Reports'),
        children: options
            .map((opt) => SimpleDialogOption(
          onPressed: () => Navigator.pop(context, opt),
          child: Text(opt),
        ))
            .toList(),
      ),
    );
    if (selected != null) {
      setState(() => _sortOption = selected);
    }
  }

  List<AnalysisModel> _applyFilters(List<AnalysisModel> reports) {
    var filtered = reports;

    if (_selectedCrop != 'All') {
      filtered = filtered.where((r) => r.cropType == _selectedCrop).toList();
    }

    if (_selectedDateRange != null) {
      filtered = filtered.where((r) {
        final date = r.date ?? DateTime.now();
        return date.isAfter(_selectedDateRange!.start) &&
            date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((r) =>
      r.cropType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (r.location ?? '').toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    switch (_sortOption) {
      case 'Date (Newest)':
        filtered.sort((a, b) => b.date!.compareTo(a.date!));
        break;
      case 'Date (Oldest)':
        filtered.sort((a, b) => a.date!.compareTo(b.date!));
        break;
      case 'Health Score (High)':
        filtered.sort((a, b) => b.healthScore.compareTo(a.healthScore));
        break;
      case 'Health Score (Low)':
        filtered.sort((a, b) => a.healthScore.compareTo(b.healthScore));
        break;
    }

    return filtered;
  }

  Future<void> _deleteReport(AnalysisModel report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Report'),
        content: const Text('Are you sure you want to delete this report?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await Provider.of<HistoryProvider>(context, listen: false).deleteReport(report.id);
    }
  }

  Future<void> _exportAllReports(List<AnalysisModel> reports) async {
    if (reports.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No reports to export')),
      );
      return;
    }

    final tempDir = Directory.systemTemp;
    final file = File('${tempDir.path}/all_reports.txt');
    final content = reports
        .map((r) =>
    'Crop: ${r.cropType}, Date: ${DateFormat('MMM d, yyyy').format(r.date!)}, Health: ${r.healthScore}%')
        .join('\n');
    await file.writeAsString(content);
    await Share.shareXFiles([XFile(file.path)], text: 'All Crop Analyzer Reports');
  }

  void _openPdfPreview(AnalysisModel report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(reportData: report.toMap()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final historyProvider = Provider.of<HistoryProvider>(context);
    final reports = _applyFilters(historyProvider.reports);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(icon: const Icon(Icons.filter_list), onPressed: _showFilterDialog),
          IconButton(icon: const Icon(Icons.sort), onPressed: _showSortOptions),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _exportAllReports(reports),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshReports,
        child: historyProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : reports.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final report = reports[index];
            return Dismissible(
              key: ValueKey(report.id),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Colors.red,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              onDismissed: (_) => _deleteReport(report),
              child: _buildReportCard(report),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showSearchDialog,
        icon: const Icon(Icons.search),
        label: const Text('Search'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.insert_drive_file_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No reports found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting filters or generating new reports.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(AnalysisModel report) {
    final date = DateFormat('MMM d, yyyy • hh:mm a').format(report.date ?? DateTime.now());
    final color = report.healthScore >= 80
        ? Colors.green
        : report.healthScore >= 50
        ? Colors.orange
        : Colors.red;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () => _openPdfPreview(report),
        onLongPress: () => _showReportOptions(report),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(Icons.agriculture, color: color),
        ),
        title: Text(
          report.cropType,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(date, style: const TextStyle(fontSize: 12)),
            if (report.location != null)
              Text(report.location!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${report.healthScore.toInt()}%',
                style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            const Text('Health', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  void _showReportOptions(AnalysisModel report) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('View Report'),
              onTap: () {
                Navigator.pop(context);
                _openPdfPreview(report);
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Generate PDF'),
              onTap: () {
                Navigator.pop(context);
                _openPdfPreview(report);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share Report'),
              onTap: () async {
                Navigator.pop(context);
                final tempDir = Directory.systemTemp;
                final file = File('${tempDir.path}/report_${report.id}.txt');
                await file.writeAsString(report.toString());
                await Share.shareXFiles([XFile(file.path)], text: 'Crop Analyzer Report');
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete Report', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteReport(report);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSearchDialog() {
    final controller = TextEditingController(text: _searchQuery);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Reports'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter crop type or location',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() => _searchQuery = controller.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }
}