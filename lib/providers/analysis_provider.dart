import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../services/ml_service.dart';
import '../services/firestore_service.dart';
import '../services/camera_service.dart';
import '../models/analysis_model.dart';
import '../services/pdf_service.dart';
import 'package:share_plus/share_plus.dart';

/// AnalysisProvider manages crop image analysis, ML inference, and history tracking.
class AnalysisProvider extends ChangeNotifier {
  final MLService _mlService = MLService.instance;
  final FirestoreService _firestoreService = FirestoreService.instance;
  final CameraService _cameraService = CameraService.instance;
  final PdfService _pdfService = PdfService();

  bool _isLoading = false;
  bool _isAnalyzing = false;
  String? _error;
  double _progress = 0.0;
  AnalysisModel? _currentResult;
  final List<AnalysisModel> _analysisHistory = [];

  bool get isLoading => _isLoading;
  bool get isAnalyzing => _isAnalyzing;
  String? get error => _error;
  double get progress => _progress;
  AnalysisModel? get currentResult => _currentResult;
  List<AnalysisModel> get analysisHistory => List.unmodifiable(_analysisHistory);

  /// Analyze a crop image using ML model.
  Future<void> analyzeImage(File imageFile) async {
    _setAnalyzing(true);
    _updateProgress(0.1);
    try {
      final processedImage = await _preprocessImage(imageFile);
      _updateProgress(0.3);

      await _mlService.loadModel('assets/models/crop_analysis_model.tflite');
      _updateProgress(0.5);

      final output = await _mlService.runModel(processedImage);
      _updateProgress(0.8);

      final result = _postprocessResults(output);
      _currentResult = result;
      _updateProgress(1.0);

      await saveAnalysis(result);
      _error = null;
    } catch (e) {
      _handleError(e);
    } finally {
      _setAnalyzing(false);
      _updateProgress(0.0);
    }
  }

  /// Capture image from camera and analyze.
  Future<void> analyzeFromCamera() async {
    try {
      final image = await _cameraService.captureImage();
      if (image != null) {
        await analyzeImage(image);
      }
    } catch (e) {
      _handleError(e);
    }
  }

  /// Pick image from gallery and analyze.
  Future<void> analyzeFromGallery() async {
    try {
      final image = await _cameraService.pickFromGallery();
      if (image != null) {
        await analyzeImage(image);
      }
    } catch (e) {
      _handleError(e);
    }
  }

  /// Save analysis result to Firestore.
  Future<void> saveAnalysis(AnalysisModel analysis) async {
    _setLoading(true);
    try {
      await _firestoreService.setDocument('analysis', analysis.id, analysis.toMap());
      _analysisHistory.add(analysis);
      notifyListeners();
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch analysis history for a specific user.
  Future<void> fetchAnalysisHistory(String userId) async {
    _setLoading(true);
    try {
      final snapshot = await _firestoreService.streamCollection('analysis').first;
      _analysisHistory
        ..clear()
        ..addAll(snapshot.docs
            .map((doc) => AnalysisModel.fromMap(doc.data()))
            .where((a) => a.userId == userId)
            .toList());
      _error = null;
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Delete a specific analysis record.
  Future<void> deleteAnalysis(String analysisId) async {
    _setLoading(true);
    try {
      await _firestoreService.deleteDocument('analysis', analysisId);
      _analysisHistory.removeWhere((a) => a.id == analysisId);
      notifyListeners();
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Clear all analysis history.
  void clearHistory() {
    _analysisHistory.clear();
    notifyListeners();
  }

  /// Retry a failed analysis.
  Future<void> retryAnalysis(File imageFile) async {
    await analyzeImage(imageFile);
  }

  /// Export analysis as PDF or JSON.
  Future<File?> exportAnalysis(String analysisId) async {
    try {
      final analysis = getAnalysisById(analysisId);
      if (analysis == null) throw Exception('Analysis not found');
      final pdfFile = await _pdfService.generateAnalysisReport(analysis);
      return pdfFile;
    } catch (e) {
      _handleError(e);
      return null;
    }
  }

  /// Share analysis report.
  Future<void> shareAnalysis(String analysisId) async {
    try {
      final file = await exportAnalysis(analysisId);
      if (file != null) {
        await Share.shareXFiles([XFile(file.path)], text: 'Crop Analysis Report');
      }
    } catch (e) {
      _handleError(e);
    }
  }

  /// Get a specific analysis by ID.
  AnalysisModel? getAnalysisById(String id) {
    try {
      return _analysisHistory.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Filter analysis history by crop type.
  List<AnalysisModel> filterByType(String type) {
    return _analysisHistory.where((a) => a.cropType.toLowerCase() == type.toLowerCase()).toList();
  }

  /// Filter analysis history by date range.
  List<AnalysisModel> filterByDate(DateTime start, DateTime end) {
    return _analysisHistory
        .where((a) => a.date.isAfter(start) && a.date.isBefore(end))
        .toList();
  }

  /// Preprocess image before ML inference.
  Future<File> _preprocessImage(File image) async {
    // Placeholder for image resizing, normalization, etc.
    await Future.delayed(const Duration(milliseconds: 200));
    return image;
  }

  /// Postprocess ML output into AnalysisModel.
  AnalysisModel _postprocessResults(List<dynamic> output) {
    // Example output interpretation
    final result = {
      'biomass': output.isNotEmpty ? output[0] : 0.0,
      'nitrogen': output.length > 1 ? output[1] : 0.0,
      'disease': output.length > 2 ? output[2] : 0.0,
      'pest': output.length > 3 ? output[3] : 0.0,
      'health': output.length > 4 ? output[4] : 0.0,
    };

    return AnalysisModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'unknown_user',
      cropType: 'Unknown',
      date: DateTime.now(),
      biomass: result['biomass'],
      nitrogenLevel: result['nitrogen'],
      diseaseProbability: result['disease'],
      pestProbability: result['pest'],
      healthScore: result['health'],
      imageUrl: '',
      notes: 'Auto-generated analysis',
    );
  }

  /// Helper: Set loading state.
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Helper: Set analyzing state.
  void _setAnalyzing(bool value) {
    _isAnalyzing = value;
    notifyListeners();
  }

  /// Helper: Update progress (0.0 to 1.0).
  void _updateProgress(double value) {
    _progress = value.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// Helper: Handle errors.
  void _handleError(dynamic error) {
    _error = error.toString();
    _isAnalyzing = false;
    _isLoading = false;
    notifyListeners();
  }
}

DOCUMENT

// lib/core/models/analysis_model.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Enum representing the type of analysis performed.
enum AnalysisType {
  biomass,
  nitrogen,
  disease,
  pest,
  health,
  general,
}

/// AnalysisModel represents a single crop analysis record in the Crop Analyzer app.
class AnalysisModel {
  final String id;
  final String userId;
  final String cropType;
  final DateTime date;
  final double biomass;
  final double nitrogenLevel;
  final double diseaseProbability;
  final double pestProbability;
  final double healthScore;
  final String imageUrl;
  final String notes;
  final String? location;
  final double? temperature;
  final double? humidity;
  final List<String> recommendations;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? metadata;

  AnalysisModel({
    required this.id,
    required this.userId,
    required this.cropType,
    required this.date,
    required this.biomass,
    required this.nitrogenLevel,
    required this.diseaseProbability,
    required this.pestProbability,
    required this.healthScore,
    required this.imageUrl,
    required this.notes,
    this.location,
    this.temperature,
    this.humidity,
    required this.recommendations,
    required this.createdAt,
    required this.updatedAt,
    this.metadata,
  });

  /// Factory constructor to create an AnalysisModel from a Map.
  factory AnalysisModel.fromMap(Map<String, dynamic> map) {
    return AnalysisModel(
      id: map['id'] ?? UniqueKey().toString(),
      userId: map['userId'] ?? '',
      cropType: map['cropType'] ?? 'Unknown',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      biomass: (map['biomass'] ?? 0).toDouble(),
      nitrogenLevel: (map['nitrogenLevel'] ?? 0).toDouble(),
      diseaseProbability: (map['diseaseProbability'] ?? 0).toDouble(),
      pestProbability: (map['pestProbability'] ?? 0).toDouble(),
      healthScore: (map['healthScore'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      notes: map['notes'] ?? '',
      location: map['location'],
      temperature: map['temperature'] != null ? (map['temperature']).toDouble() : null,
      humidity: map['humidity'] != null ? (map['humidity']).toDouble() : null,
      recommendations: map['recommendations'] != null
          ? List<String>.from(map['recommendations'])
          : [],
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] ?? '') ?? DateTime.now(),
      metadata: map['metadata'] != null
          ? Map<String, dynamic>.from(map['metadata'])
          : {},
    );
  }

  /// Converts AnalysisModel to a Map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'cropType': cropType,
      'date': date.toIso8601String(),
      'biomass': biomass,
      'nitrogenLevel': nitrogenLevel,
      'diseaseProbability': diseaseProbability,
      'pestProbability': pestProbability,
      'healthScore': healthScore,
      'imageUrl': imageUrl,
      'notes': notes,
      'location': location,
      'temperature': temperature,
      'humidity': humidity,
      'recommendations': recommendations,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'metadata': metadata,
    };
  }

  /// Factory constructor to create an AnalysisModel from a JSON string.
  factory AnalysisModel.fromJson(String jsonStr) {
    final Map<String, dynamic> map = jsonDecode(jsonStr);
    return AnalysisModel.fromMap(map);
  }

  /// Converts AnalysisModel to a JSON string.
  String toJson() => jsonEncode(toMap());

  /// Creates a copy of the AnalysisModel with optional modifications.
  AnalysisModel copyWith({
    String? id,
    String? userId,
    String? cropType,
    DateTime? date,
    double? biomass,
    double? nitrogenLevel,
    double? diseaseProbability,
    double? pestProbability,
    double? healthScore,
    String? imageUrl,
    String? notes,
    String? location,
    double? temperature,
    double? humidity,
    List<String>? recommendations,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
  }) {
    return AnalysisModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      cropType: cropType ?? this.cropType,
      date: date ?? this.date,
      biomass: biomass ?? this.biomass,
      nitrogenLevel: nitrogenLevel ?? this.nitrogenLevel,
      diseaseProbability: diseaseProbability ?? this.diseaseProbability,
      pestProbability: pestProbability ?? this.pestProbability,
      healthScore: healthScore ?? this.healthScore,
      imageUrl: imageUrl ?? this.imageUrl,
      notes: notes ?? this.notes,
      location: location ?? this.location,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      recommendations: recommendations ?? this.recommendations,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Factory constructor for an empty analysis.
  factory AnalysisModel.empty() {
    return AnalysisModel(
      id: UniqueKey().toString(),
      userId: '',
      cropType: 'Unknown',
      date: DateTime.now(),
      biomass: 0.0,
      nitrogenLevel: 0.0,
      diseaseProbability: 0.0,
      pestProbability: 0.0,
      healthScore: 0.0,
      imageUrl: '',
      notes: '',
      location: null,
      temperature: null,
      humidity: null,
      recommendations: const [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      metadata: const {},
    );
  }

  /// Factory constructor to create an AnalysisModel from ML model output.
  factory AnalysisModel.fromMLResult(List<dynamic> output) {
    return AnalysisModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'unknown_user',
      cropType: 'Unknown',
      date: DateTime.now(),
      biomass: output.isNotEmpty ? (output[0] as num).toDouble() : 0.0,
      nitrogenLevel: output.length > 1 ? (output[1] as num).toDouble() : 0.0,
      diseaseProbability: output.length > 2 ? (output[2] as num).toDouble() : 0.0,
      pestProbability: output.length > 3 ? (output[3] as num).toDouble() : 0.0,
      healthScore: output.length > 4 ? (output[4] as num).toDouble() : 0.0,
      imageUrl: '',
      notes: 'Generated from ML model',
      location: null,
      temperature: null,
      humidity: null,
      recommendations: const [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      metadata: const {},
    );
  }

  /// Returns true if the crop is healthy.
  bool get isHealthy => healthScore >= 80.0;

  /// Returns true if disease probability is significant.
  bool get hasDisease => diseaseProbability > 0.3;

  /// Returns true if pest probability is significant.
  bool get hasPest => pestProbability > 0.3;

  /// Returns true if crop needs attention.
  bool get needsAttention => hasDisease || hasPest || healthScore < 60.0;

  /// Returns a textual health status.
  String get healthStatus {
    if (healthScore >= 85) return 'Excellent';
    if (healthScore >= 70) return 'Good';
    if (healthScore >= 50) return 'Fair';
    return 'Poor';
  }

  /// Returns a color based on health score.
  Color get healthColor {
    if (healthScore >= 85) return Colors.green;
    if (healthScore >= 70) return Colors.lightGreen;
    if (healthScore >= 50) return Colors.orange;
    return Colors.red;
  }

  /// Returns a formatted date string (e.g., "12 Mar 2026").
  String get formattedDate {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Returns biomass category.
  String get biomassCategory {
    if (biomass < 0.3) return 'Low';
    if (biomass < 0.7) return 'Medium';
    return 'High';
  }

  /// Returns nitrogen category.
  String get nitrogenCategory {
    if (nitrogenLevel < 2.0) return 'Deficient';
    if (nitrogenLevel < 4.0) return 'Adequate';
    return 'Excess';
  }

  @override
  String toString() {
    return 'AnalysisModel(id: $id, cropType: $cropType, healthScore: $healthScore, '
        'biomass: $biomass, nitrogenLevel: $nitrogenLevel, diseaseProbability: $diseaseProbability, '
        'pestProbability: $pestProbability, date: $date)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AnalysisModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}