import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:typed_data';
import '../../../models/crop_data_model.dart';
import '../../../models/prediction_result_model.dart';
import '../../../models/test_result_model.dart';
import '../../../core/services/crop_model_service.dart';
import '../../../core/services/image_preprocessing_service.dart';
import '../../../core/database/test_results_database.dart';

/// Controller for managing crop model testing and predictions
class CropTestController extends GetxController {
  // Services
  final CropModelService _modelService = CropModelService.instance;
  final TestResultsDatabase _database = TestResultsDatabase.instance;

  // Observable state
  final isLoading = false.obs;
  final isModelLoaded = false.obs;
  final currentCropData = Rx<CropData?>(null);
  final currentPrediction = Rx<PredictionResult?>(null);
  final currentTestResult = Rx<TestResult?>(null);
  final allCropData = Rx<CropDataList?>(null);
  final testHistory = <TestResult>[].obs;
  final errorMessage = ''.obs;

  // Statistics
  final totalTests = 0.obs;
  final averageAccuracy = 0.0.obs;
  final goodPredictions = 0.obs;
  final excellentPredictions = 0.obs;

  @override
  void onInit() {
    super.onInit();
    print('🎮 CropTestController initialized');
    _initialize();
  }

  /// Initialize controller
  Future<void> _initialize() async {
    try {
      isLoading.value = true;

      // Initialize database
      await _database.init();
      print('✅ Database initialized');

      // Load crop reference data
      await loadCropData();

      // Load model
      await loadModel();

      // Load test history
      await loadTestHistory();

      // Update statistics
      updateStatistics();

      isLoading.value = false;
      print('✅ Controller initialization complete');
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Initialization failed: $e';
      print('❌ Initialization error: $e');

      Get.snackbar(
        'Error',
        'Failed to initialize: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }

  /// Load crop reference data from assets
  Future<void> loadCropData() async {
    try {
      print('📦 Loading crop reference data...');
      final cropDataList = await CropDataList.loadFromAssets();
      allCropData.value = cropDataList;
      print('✅ Loaded ${cropDataList.crops.length} crops');
    } catch (e) {
      print('❌ Error loading crop data: $e');
      throw Exception('Failed to load crop data: $e');
    }
  }

  /// Load TFLite model
  Future<void> loadModel() async {
    try {
      print('🤖 Loading ML model...');
      await _modelService.loadModel();
      isModelLoaded.value = true;
      print('✅ Model loaded successfully');

      Get.snackbar(
        'Success',
        'Model loaded successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      isModelLoaded.value = false;
      print('❌ Error loading model: $e');
      throw Exception('Failed to load model: $e');
    }
  }

  /// Select a crop for testing
  void selectCrop(CropData crop) {
    currentCropData.value = crop;
    currentPrediction.value = null;
    currentTestResult.value = null;
    print('🌾 Selected crop: ${crop.name}');
  }

  /// Run prediction on crop reference image
  Future<void> runPredictionOnReferenceCrop() async {
    if (currentCropData.value == null) {
      Get.snackbar(
        'Error',
        'Please select a crop first',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final crop = currentCropData.value!;
      print('🔍 Running prediction for: ${crop.name}');

      // Load image from assets
      final image = await ImagePreprocessingService.loadImageFromAssets(
        crop.imagePath,
      );

      if (image == null) {
        throw Exception('Failed to load crop image');
      }

      // Run prediction
      final prediction = await _modelService.predict(
        image,
        cropName: crop.name,
      );

      currentPrediction.value = prediction;

      // Create test result
      final testResult = TestResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        cropName: crop.name,
        referenceBiomass: crop.biomass,
        referenceNitrogen: crop.nitrogen,
        predictedBiomass: prediction.predictedBiomass,
        predictedNitrogen: prediction.predictedNitrogen,
        timestamp: DateTime.now(),
        imagePath: crop.imagePath,
      );

      currentTestResult.value = testResult;

      // Save to database
      await _database.addTestResult(testResult);

      // Update history and statistics
      await loadTestHistory();
      updateStatistics();

      isLoading.value = false;

      // Show result
      _showPredictionResult(testResult);

      print('✅ Prediction complete');
      print('📊 Biomass Accuracy: ${testResult.biomassAccuracy.toStringAsFixed(2)}%');
      print('📊 Nitrogen Accuracy: ${testResult.nitrogenAccuracy.toStringAsFixed(2)}%');
      print('📊 Overall Accuracy: ${testResult.overallAccuracy.toStringAsFixed(2)}%');
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Prediction failed: $e';
      print('❌ Prediction error: $e');

      Get.snackbar(
        'Error',
        'Prediction failed: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }

  /// Run prediction on custom image
  Future<void> runPredictionOnCustomImage(
      Uint8List imageBytes, {
        String? cropName,
        double? referenceBiomass,
        double? referenceNitrogen,
      }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      print('🔍 Running prediction on custom image...');

      // Load image from bytes
      final image = ImagePreprocessingService.loadImageFromBytes(imageBytes);

      if (image == null) {
        throw Exception('Failed to load image');
      }

      // Run prediction
      final prediction = await _modelService.predict(
        image,
        cropName: cropName ?? 'Unknown',
      );

      currentPrediction.value = prediction;

      // Create test result if reference values provided
      if (referenceBiomass != null && referenceNitrogen != null) {
        final testResult = TestResult(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          cropName: cropName ?? 'Unknown',
          referenceBiomass: referenceBiomass,
          referenceNitrogen: referenceNitrogen,
          predictedBiomass: prediction.predictedBiomass,
          predictedNitrogen: prediction.predictedNitrogen,
          timestamp: DateTime.now(),
          imagePath: 'custom_image',
        );

        currentTestResult.value = testResult;

        // Save to database
        await _database.addTestResult(testResult);

        // Update history and statistics
        await loadTestHistory();
        updateStatistics();

        _showPredictionResult(testResult);
      } else {
        // Just show prediction without accuracy
        Get.snackbar(
          'Prediction Complete',
          'Biomass: ${prediction.predictedBiomass.toStringAsFixed(2)} g/m²\nNitrogen: ${prediction.predictedNitrogen.toStringAsFixed(2)}%',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.blue,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      }

      isLoading.value = false;
      print('✅ Custom image prediction complete');
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Prediction failed: $e';
      print('❌ Custom image prediction error: $e');

      Get.snackbar(
        'Error',
        'Prediction failed: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }

  /// Show prediction result dialog
  void _showPredictionResult(TestResult result) {
    final accuracyColor = result.isExcellentPrediction
        ? Colors.green
        : result.isGoodPrediction
        ? Colors.blue
        : Colors.orange;

    Get.snackbar(
      '${result.accuracyCategory} Prediction',
      'Overall Accuracy: ${result.overallAccuracy.toStringAsFixed(2)}%\n'
          'Biomass: ${result.predictedBiomass.toStringAsFixed(2)} g/m²\n'
          'Nitrogen: ${result.predictedNitrogen.toStringAsFixed(2)}%',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: accuracyColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }

  /// Load test history from database
  Future<void> loadTestHistory({int limit = 50}) async {
    try {
      final history = _database.getRecentTestResults(limit: limit);
      testHistory.value = history;
      print('📜 Loaded ${history.length} test results');
    } catch (e) {
      print('❌ Error loading test history: $e');
    }
  }

  /// Update statistics
  void updateStatistics() {
    try {
      final stats = _database.getStatistics();
      totalTests.value = stats['total_tests'] ?? 0;
      averageAccuracy.value = stats['average_accuracy'] ?? 0.0;
      goodPredictions.value = stats['good_predictions'] ?? 0;
      excellentPredictions.value = stats['excellent_predictions'] ?? 0;

      print('📊 Statistics updated:');
      print('   Total Tests: ${totalTests.value}');
      print('   Average Accuracy: ${averageAccuracy.value.toStringAsFixed(2)}%');
      print('   Good Predictions: ${goodPredictions.value}');
      print('   Excellent Predictions: ${excellentPredictions.value}');
    } catch (e) {
      print('❌ Error updating statistics: $e');
    }
  }

  /// Get test results for specific crop
  List<TestResult> getTestResultsForCrop(String cropName) {
    return _database.getTestResultsByCrop(cropName);
  }

  /// Get statistics for specific crop
  Map<String, dynamic> getStatisticsForCrop(String cropName) {
    return _database.getStatisticsByCrop(cropName);
  }

  /// Delete test result
  Future<void> deleteTestResult(String id) async {
    try {
      await _database.deleteTestResult(id);
      await loadTestHistory();
      updateStatistics();

      Get.snackbar(
        'Success',
        'Test result deleted',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      print('❌ Error deleting test result: $e');
      Get.snackbar(
        'Error',
        'Failed to delete test result',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Clear all test results
  Future<void> clearAllTestResults() async {
    try {
      await _database.deleteAllTestResults();
      testHistory.clear();
      currentTestResult.value = null;
      updateStatistics();

      Get.snackbar(
        'Success',
        'All test results cleared',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      print('❌ Error clearing test results: $e');
      Get.snackbar(
        'Error',
        'Failed to clear test results',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Export test results to JSON
  List<Map<String, dynamic>> exportTestResults() {
    return _database.exportToJson();
  }

  /// Import test results from JSON
  Future<void> importTestResults(List<Map<String, dynamic>> jsonList) async {
    try {
      await _database.importFromJson(jsonList);
      await loadTestHistory();
      updateStatistics();

      Get.snackbar(
        'Success',
        'Test results imported successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      print('❌ Error importing test results: $e');
      Get.snackbar(
        'Error',
        'Failed to import test results',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Get model info
  Map<String, dynamic> getModelInfo() {
    return _modelService.getModelInfo();
  }

  /// Check if model is loaded
  bool get modelLoaded => _modelService.isLoaded;

  /// Get database statistics
  Map<String, dynamic> getDatabaseStatistics() {
    return _database.getStatistics();
  }

  /// Print database statistics
  void printDatabaseStatistics() {
    _database.printStatistics();
  }

  /// Reset current test
  void resetCurrentTest() {
    currentPrediction.value = null;
    currentTestResult.value = null;
    errorMessage.value = '';
    print('🔄 Current test reset');
  }

  /// Reload all data
  Future<void> reloadAllData() async {
    try {
      isLoading.value = true;

      await loadCropData();
      await loadTestHistory();
      updateStatistics();

      isLoading.value = false;

      Get.snackbar(
        'Success',
        'Data reloaded successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      isLoading.value = false;
      print('❌ Error reloading data: $e');
      Get.snackbar(
        'Error',
        'Failed to reload data',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  @override
  void onClose() {
    print('🔒 CropTestController closed');
    super.onClose();
  }
}
