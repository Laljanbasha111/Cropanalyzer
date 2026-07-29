import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

// Import YOLO service
import '../core/services/yolo_model_service.dart';

// Import your actual service files
// import '../services/ml_service.dart';
// import '../services/firestore_service.dart';
// import '../services/camera_service.dart';
// import '../services/pdf_service.dart';
import '../models/analysis_model.dart';

/// AnalysisProvider manages crop image analysis, ML inference, and history tracking.
class AnalysisProvider extends ChangeNotifier {
  // ✅ YOLO Service Integration
  final YoloModelService _yoloService = YoloModelService();
  bool _yoloInitialized = false;
  Map<String, dynamic>? _yoloResults;

  // ✅ Commented out until services are created
  // final MLService _mlService = MLService.instance;
  // final FirestoreService _firestoreService = FirestoreService.instance;
  // final CameraService _cameraService = CameraService.instance;
  // final PdfService _pdfService = PdfService();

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

  // ✅ NEW: YOLO-specific getters
  Map<String, dynamic>? get yoloResults => _yoloResults;
  bool get yoloInitialized => _yoloInitialized;

  String? get nitrogenStatus => _yoloResults?['nitrogen']?['topPrediction']?['label'];
  double? get nitrogenConfidence => _yoloResults?['nitrogen']?['topPrediction']?['confidence'];

  String? get cropType => _yoloResults?['croptype']?['topPrediction']?['label'];
  double? get cropTypeConfidence => _yoloResults?['croptype']?['topPrediction']?['confidence'];

  String? get biomassLevel => _yoloResults?['biomass']?['topPrediction']?['label'];
  double? get biomassConfidence => _yoloResults?['biomass']?['topPrediction']?['confidence'];

  // ✅ NEW: Initialize YOLO models
  Future<void> initializeYoloModels() async {
    if (_yoloInitialized) {
      debugPrint('⚠️ YOLO models already initialized');
      return;
    }

    try {
      debugPrint('🔄 Initializing YOLO models...');
      await _yoloService.initialize();
      _yoloInitialized = true;
      notifyListeners();
      debugPrint('✅ YOLO models initialized successfully');
    } catch (e) {
      _error = 'Failed to initialize YOLO models: $e';
      _yoloInitialized = false;
      notifyListeners();
      debugPrint('❌ YOLO initialization error: $e');
    }
  }

  /// ✅ NEW: Analyze image using YOLO models (real-time detection)
  Future<void> analyzeImageWithYolo(File imageFile) async {
    _setAnalyzing(true);
    _updateProgress(0.1);

    try {
      debugPrint('🔍 Starting YOLO analysis...');

      // Initialize YOLO if not already done
      if (!_yoloInitialized) {
        await initializeYoloModels();
      }
      _updateProgress(0.3);

      // Run YOLO inference on all three models
      _yoloResults = await _yoloService.runAllModels(imageFile.path);
      _updateProgress(0.8);

      // Convert YOLO results to AnalysisModel
      final result = _convertYoloToAnalysisModel(imageFile.path);
      _currentResult = result;
      _updateProgress(1.0);

      await saveAnalysis(result);
      _error = null;

      debugPrint('✅ YOLO analysis complete');
      debugPrint('   Nitrogen: $nitrogenStatus (${nitrogenConfidence?.toStringAsFixed(1)}%)');
      debugPrint('   Crop Type: $cropType (${cropTypeConfidence?.toStringAsFixed(1)}%)');
      debugPrint('   Biomass: $biomassLevel (${biomassConfidence?.toStringAsFixed(1)}%)');
    } catch (e) {
      _handleError(e);
      debugPrint('❌ YOLO analysis error: $e');
    } finally {
      _setAnalyzing(false);
      _updateProgress(0.0);
    }
  }

  /// ✅ ORIGINAL: Analyze a crop image using ML model (your existing method)
  Future<void> analyzeImage(File imageFile) async {
    _setAnalyzing(true);
    _updateProgress(0.1);
    try {
      final processedImage = await _preprocessImage(imageFile);
      _updateProgress(0.3);

      // ✅ Uncomment when MLService is ready
      // await _mlService.loadModel('assets/models/crop_analysis_model.tflite');
      _updateProgress(0.5);

      // ✅ Uncomment when MLService is ready
      // final output = await _mlService.runModel(processedImage);
      final output = [0.8, 3.5, 0.2, 0.1, 85.0]; // Mock data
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

  /// ✅ NEW: Convert YOLO results to AnalysisModel
  AnalysisModel _convertYoloToAnalysisModel(String imagePath) {
    final now = DateTime.now();

    // Extract values from YOLO results
    final nitrogenValue = _mapNitrogenToValue(nitrogenStatus ?? 'Unknown');
    final biomassValue = _mapBiomassToValue(biomassLevel ?? 'Unknown');
    final healthScore = _calculateHealthScore();

    return AnalysisModel(
      id: now.millisecondsSinceEpoch.toString(),
      userId: 'unknown_user', // Replace with actual user ID
      cropType: cropType ?? 'Unknown',
      date: now,
      biomass: biomassValue,
      nitrogenLevel: nitrogenValue,
      diseaseProbability: 0.0, // YOLO doesn't detect disease yet
      pestProbability: 0.0, // YOLO doesn't detect pests yet
      healthScore: healthScore,
      imageUrl: imagePath,
      notes: 'YOLO-based analysis',
      recommendations: _generateRecommendations(),
      createdAt: now,
      updatedAt: now,
    );
  }

  /// ✅ NEW: Map nitrogen status to numeric value
  double _mapNitrogenToValue(String status) {
    switch (status.toLowerCase()) {
      case 'nitrogen_deficient':
        return 1.5;
      case 'nitrogen_sufficient':
        return 3.5;
      case 'nitrogen_excess':
        return 5.0;
      default:
        return 0.0;
    }
  }

  /// ✅ NEW: Map biomass level to numeric value
  double _mapBiomassToValue(String level) {
    switch (level.toLowerCase()) {
      case 'low_biomass':
        return 0.3;
      case 'medium_biomass':
        return 0.6;
      case 'high_biomass':
        return 0.85;
      case 'very_high_biomass':
        return 1.0;
      default:
        return 0.0;
    }
  }

  /// ✅ NEW: Calculate overall health score
  double _calculateHealthScore() {
    double score = 50.0; // Base score

    // Adjust based on nitrogen
    if (nitrogenStatus == 'Nitrogen_Sufficient') {
      score += 20.0;
    } else if (nitrogenStatus == 'Nitrogen_Deficient') {
      score -= 15.0;
    }

    // Adjust based on biomass
    if (biomassLevel == 'High_Biomass' || biomassLevel == 'Very_High_Biomass') {
      score += 20.0;
    } else if (biomassLevel == 'Low_Biomass') {
      score -= 10.0;
    }

    // Add confidence bonus
    final avgConfidence = ((nitrogenConfidence ?? 0) +
        (cropTypeConfidence ?? 0) +
        (biomassConfidence ?? 0)) / 3;
    score += (avgConfidence / 10);

    return score.clamp(0.0, 100.0);
  }

  /// ✅ NEW: Generate recommendations based on YOLO results
  List<String> _generateRecommendations() {
    List<String> recommendations = [];

    // Nitrogen recommendations
    if (nitrogenStatus == 'Nitrogen_Deficient') {
      recommendations.add('⚠️ Apply nitrogen-rich fertilizer (Urea or Ammonium Nitrate)');
      recommendations.add('💧 Ensure adequate irrigation for nutrient uptake');
    } else if (nitrogenStatus == 'Nitrogen_Excess') {
      recommendations.add('⚠️ Reduce nitrogen fertilizer application');
      recommendations.add('🌱 Consider planting nitrogen-fixing cover crops');
    } else if (nitrogenStatus == 'Nitrogen_Sufficient') {
      recommendations.add('✅ Nitrogen levels are optimal - maintain current practices');
    }

    // Biomass recommendations
    if (biomassLevel == 'Low_Biomass') {
      recommendations.add('📊 Low biomass detected - check soil health and water availability');
      recommendations.add('🌾 Consider crop rotation or soil amendments');
    } else if (biomassLevel == 'High_Biomass' || biomassLevel == 'Very_High_Biomass') {
      recommendations.add('✅ Excellent biomass - crop is thriving');
      recommendations.add('📅 Monitor for optimal harvest timing');
    }

    // Crop-specific recommendations
    if (cropType != null && cropType != 'Unknown') {
      recommendations.add('🌿 Detected crop: ${cropType?.replaceAll('_', ' ')}');
    }

    return recommendations;
  }

  /// Capture image from camera and analyze.
  Future<void> analyzeFromCamera() async {
    try {
      // ✅ Uncomment when CameraService is ready
      // final image = await _cameraService.captureImage();
      // if (image != null) {
      //   await analyzeImageWithYolo(image); // Use YOLO
      // }
      _handleError('Camera service not implemented yet');
    } catch (e) {
      _handleError(e);
    }
  }

  /// Pick image from gallery and analyze.
  Future<void> analyzeFromGallery() async {
    try {
      // ✅ Uncomment when CameraService is ready
      // final image = await _cameraService.pickFromGallery();
      // if (image != null) {
      //   await analyzeImageWithYolo(image); // Use YOLO
      // }
      _handleError('Gallery picker not implemented yet');
    } catch (e) {
      _handleError(e);
    }
  }

  /// Save analysis result to Firestore.
  Future<void> saveAnalysis(AnalysisModel analysis) async {
    _setLoading(true);
    try {
      // ✅ Uncomment when FirestoreService is ready
      // await _firestoreService.setDocument('analysis', analysis.id, analysis.toMap());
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
      // ✅ Uncomment when FirestoreService is ready
      // final snapshot = await _firestoreService.streamCollection('analysis').first;
      // _analysisHistory
      //   ..clear()
      //   ..addAll(snapshot.docs
      //       .map((doc) => AnalysisModel.fromMap(doc.data()))
      //       .where((a) => a.userId == userId)
      //       .toList());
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
      // ✅ Uncomment when FirestoreService is ready
      // await _firestoreService.deleteDocument('analysis', analysisId);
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

  /// ✅ NEW: Clear YOLO results
  void clearYoloResults() {
    _yoloResults = null;
    notifyListeners();
  }

  /// Retry a failed analysis.
  Future<void> retryAnalysis(File imageFile) async {
    await analyzeImageWithYolo(imageFile); // Use YOLO by default
  }

  /// Export analysis as PDF.
  Future<File?> exportAnalysis(String analysisId) async {
    try {
      final analysis = getAnalysisById(analysisId);
      if (analysis == null) throw Exception('Analysis not found');

      // ✅ Uncomment when PdfService is ready
      // final pdfFile = await _pdfService.generateAnalysisReport(analysis);
      // return pdfFile;

      throw UnimplementedError('PDF service not implemented yet');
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
        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'Crop Analysis Report',
        );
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
    return _analysisHistory
        .where((a) => a.cropType.toLowerCase() == type.toLowerCase())
        .toList();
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
    final now = DateTime.now();
    return AnalysisModel(
      id: now.millisecondsSinceEpoch.toString(),
      userId: 'unknown_user',
      cropType: 'Unknown',
      date: now,
      biomass: output.isNotEmpty ? (output[0] as num).toDouble() : 0.0,
      nitrogenLevel: output.length > 1 ? (output[1] as num).toDouble() : 0.0,
      diseaseProbability: output.length > 2 ? (output[2] as num).toDouble() : 0.0,
      pestProbability: output.length > 3 ? (output[3] as num).toDouble() : 0.0,
      healthScore: output.length > 4 ? (output[4] as num).toDouble() : 0.0,
      imageUrl: '',
      notes: 'Auto-generated analysis',
      recommendations: const [],
      createdAt: now,
      updatedAt: now,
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

  @override
  void dispose() {
    _yoloService.dispose();
    super.dispose();
  }
}