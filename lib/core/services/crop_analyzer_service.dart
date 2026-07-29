import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';

/// Comprehensive Crop Analyzer Service using ONNX Runtime
/// Handles 20 specialized models: 10 Nitrogen + 9 Biomass + 1 Croptype
class CropAnalyzerService {
  static final CropAnalyzerService _instance = CropAnalyzerService._internal();
  factory CropAnalyzerService() => _instance;
  CropAnalyzerService._internal();

  Map<String, OrtSession?> _sessions = {};
  bool _isInitialized = false;

  // Crop names mapping (file names use underscores)
  final Map<String, String> cropNameMapping = {
    'chickpea': 'chick_pea',
    'common_bean': 'common_bean',
    'cow_pea': 'cow_pea',
    'finger_millet': 'finger_millet',
    'groundnut': 'ground_nut',
    'maize': 'maize',
    'mung_bean': 'mung_bean',
    'pearl_millet': 'pearl_millet',
    'pigeon_pea': 'pigeon_pea',
    'sorghum': 'sorghum',
  };

  final List<String> cropNames = [
    'chickpea',
    'common_bean',
    'cow_pea',
    'finger_millet',
    'groundnut',
    'maize',
    'mung_bean',
    'pearl_millet',
    'pigeon_pea',
    'sorghum',
  ];

  // Display names for UI
  final Map<String, String> cropDisplayNames = {
    'chickpea': 'Chickpea',
    'common_bean': 'Common Bean',
    'cow_pea': 'Cow Pea',
    'finger_millet': 'Finger Millet',
    'groundnut': 'Groundnut',
    'maize': 'Maize',
    'mung_bean': 'Mung Bean',
    'pearl_millet': 'Pearl Millet',
    'pigeon_pea': 'Pigeon Pea',
    'sorghum': 'Sorghum',
  };

  bool get isInitialized => _isInitialized;

  /// Initialize ONNX Runtime and load all models
  Future<void> initialize() async {
    if (_isInitialized) {
      print('⚠️ CropAnalyzer already initialized');
      return;
    }

    try {
      print('🚀 Initializing ONNX Runtime...');
      OrtEnv.instance.init();

      print('📦 Loading models...');
      await _loadModels();

      _isInitialized = true;

      int loadedCount = _sessions.values.where((s) => s != null).length;
      int totalModels = 20; // 10 nitrogen + 9 biomass + 1 croptype

      print('✅ CropAnalyzer initialized successfully!');
      print('📊 Loaded $loadedCount/$totalModels models');

      if (loadedCount < totalModels) {
        print('⚠️ Some models failed to load. Check logs above.');
      }
    } catch (e) {
      print('❌ Failed to initialize CropAnalyzer: $e');
      _isInitialized = false;
      rethrow;
    }
  }

  /// Load all ONNX models
  Future<void> _loadModels() async {
    // Load Nitrogen models (10 crops)
    print('📥 Loading Nitrogen models...');
    for (var crop in cropNames) {
      String fileName = cropNameMapping[crop]!;
      await _loadModel(
        'nitrogen_$crop',
        'assets/models/nitrogen/nitrogen_${fileName}_resnet50_optimized.onnx',
      );
    }

    // Load Biomass models (9 crops - no pigeon_pea biomass model)
    print('📥 Loading Biomass models...');
    List<String> biomassCrops = cropNames.where((c) => c != 'pigeon_pea').toList();
    for (var crop in biomassCrops) {
      await _loadModel(
        'biomass_$crop',
        'assets/models/biomass/multimodal_biomass_${crop}_optimized.onnx',
      );
    }

    // Load Croptype detection model
    print('📥 Loading Croptype model...');
    await _loadModel('croptype', 'assets/models/croptype/best.onnx');
  }

  /// Load individual ONNX model
  Future<void> _loadModel(String key, String assetPath) async {
    try {
      final modelBytes = await rootBundle.load(assetPath);
      final bytes = modelBytes.buffer.asUint8List();

      // ✅ CORRECT API for onnxruntime 1.4.1
      final sessionOptions = OrtSessionOptions();
      final session = OrtSession.fromBuffer(bytes, sessionOptions);

      _sessions[key] = session;
      print('  ✅ Loaded: $key');
    } catch (e) {
      print('  ❌ Failed to load $key: $e');
      _sessions[key] = null;
    }
  }

  /// Main analysis method - analyzes crop image
  Future<AnalysisResult> analyzeCrop(
      Uint8List imageBytes, {
        String? cropType,
        bool detectCropType = true,
      }) async {
    if (!_isInitialized) {
      print('⚠️ Service not initialized. Initializing now...');
      await initialize();
    }

    try {
      print('🔍 Starting crop analysis...');

      // Decode image
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        return AnalysisResult(error: 'Failed to decode image');
      }
      print('✅ Image decoded: ${image.width}x${image.height}');

      String detectedCrop = cropType ?? '';
      double confidence = 0.0;

      // Detect crop type if not provided
      if (detectCropType && (cropType == null || cropType.isEmpty)) {
        print('🌾 Detecting crop type...');
        final cropResult = await _predictCropType(image);
        detectedCrop = cropResult['crop'];
        confidence = cropResult['confidence'];
        print('✅ Detected: $detectedCrop (${(confidence * 100).toStringAsFixed(1)}%)');
      } else if (cropType != null) {
        detectedCrop = cropType;
        confidence = 1.0;
        print('ℹ️ Using provided crop type: $detectedCrop');
      }

      // Predict nitrogen level
      print('🧪 Predicting nitrogen level...');
      final nitrogen = await _predictNitrogen(image, detectedCrop);
      if (nitrogen != null) {
        print('✅ Nitrogen: ${nitrogen.toStringAsFixed(2)}');
      } else {
        print('⚠️ Nitrogen prediction failed');
      }

      // Predict biomass
      print('🌱 Predicting biomass...');
      final biomass = await _predictBiomass(image, detectedCrop);
      if (biomass != null) {
        print('✅ Biomass: ${biomass.toStringAsFixed(2)}');
      } else {
        print('⚠️ Biomass prediction failed');
      }

      print('🎉 Analysis complete!');

      return AnalysisResult(
        cropType: detectedCrop,
        cropDisplayName: cropDisplayNames[detectedCrop] ?? detectedCrop,
        confidence: confidence,
        nitrogenLevel: nitrogen,
        biomass: biomass,
      );
    } catch (e) {
      print('❌ Analysis error: $e');
      return AnalysisResult(error: e.toString());
    }
  }

  /// Predict crop type from image
  Future<Map<String, dynamic>> _predictCropType(img.Image image) async {
    final session = _sessions['croptype'];
    if (session == null) {
      print('❌ Croptype model not loaded');
      return {'crop': 'unknown', 'confidence': 0.0};
    }

    try {
      final input = _preprocessImage(image);

      // ✅ CORRECT API for onnxruntime 1.4.1
      final inputOrt = OrtValueTensor.createTensorWithDataList(
        input,
        [1, 3, 224, 224],
      );

      final runOptions = OrtRunOptions();
      final inputs = {'images': inputOrt};
      final outputs = session.run(runOptions, inputs);

      // Get output data
      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;

      // Handle nested list structure
      List<double> probabilities;
      if (outputData[0] is List) {
        probabilities = (outputData[0] as List).cast<double>();
      } else {
        probabilities = outputData.cast<double>();
      }

      // Find max probability
      int maxIndex = 0;
      double maxValue = probabilities[0];
      for (int i = 1; i < probabilities.length; i++) {
        if (probabilities[i] > maxValue) {
          maxValue = probabilities[i];
          maxIndex = i;
        }
      }

      // Release resources
      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      if (maxIndex < cropNames.length) {
        return {
          'crop': cropNames[maxIndex],
          'confidence': maxValue,
        };
      } else {
        return {'crop': 'unknown', 'confidence': 0.0};
      }
    } catch (e) {
      print('❌ Crop type prediction error: $e');
      return {'crop': 'unknown', 'confidence': 0.0};
    }
  }

  /// Predict nitrogen level for specific crop
  Future<double?> _predictNitrogen(img.Image image, String cropType) async {
    final session = _sessions['nitrogen_$cropType'];
    if (session == null) {
      print('⚠️ Nitrogen model not available for: $cropType');
      return null;
    }

    try {
      final input = _preprocessImage(image);

      // ✅ CORRECT API for onnxruntime 1.4.1
      final inputOrt = OrtValueTensor.createTensorWithDataList(
        input,
        [1, 3, 224, 224],
      );

      final runOptions = OrtRunOptions();
      final inputs = {'input': inputOrt};
      final outputs = session.run(runOptions, inputs);

      // Get output data
      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;

      // Handle nested list structure
      double nitrogenLevel;
      if (outputData[0] is List) {
        nitrogenLevel = (outputData[0] as List)[0] as double;
      } else {
        nitrogenLevel = outputData[0] as double;
      }

      // Release resources
      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      return nitrogenLevel;
    } catch (e) {
      print('❌ Nitrogen prediction error for $cropType: $e');
      return null;
    }
  }

  /// Predict biomass for specific crop
  Future<double?> _predictBiomass(img.Image image, String cropType) async {
    final session = _sessions['biomass_$cropType'];
    if (session == null) {
      print('⚠️ Biomass model not available for: $cropType');
      return null;
    }

    try {
      final input = _preprocessImage(image);

      // ✅ CORRECT API for onnxruntime 1.4.1
      final inputOrt = OrtValueTensor.createTensorWithDataList(
        input,
        [1, 3, 224, 224],
      );

      final runOptions = OrtRunOptions();
      final inputs = {'input': inputOrt};
      final outputs = session.run(runOptions, inputs);

      // Get output data
      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;

      // Handle nested list structure
      double biomassValue;
      if (outputData[0] is List) {
        biomassValue = (outputData[0] as List)[0] as double;
      } else {
        biomassValue = outputData[0] as double;
      }

      // Release resources
      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      return biomassValue;
    } catch (e) {
      print('❌ Biomass prediction error for $cropType: $e');
      return null;
    }
  }

  /// Preprocess image for ONNX model input
  /// Resizes to 224x224 and normalizes to [0, 1]
  /// Returns CHW format (Channel, Height, Width)
  List<double> _preprocessImage(img.Image image) {
    // Resize to 224x224
    final resized = img.copyResize(image, width: 224, height: 224);
    final List<double> input = [];

    // Convert to CHW format (Channel, Height, Width)
    // R channel
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);
        input.add(pixel.r / 255.0);
      }
    }

    // G channel
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);
        input.add(pixel.g / 255.0);
      }
    }

    // B channel
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);
        input.add(pixel.b / 255.0);
      }
    }

    return input;
  }

  /// Get list of available crops
  List<String> getAvailableCrops() {
    return List.unmodifiable(cropNames);
  }

  /// Get display name for crop
  String getCropDisplayName(String cropName) {
    return cropDisplayNames[cropName] ?? cropName;
  }

  /// Check if specific model is loaded
  bool isModelLoaded(String modelKey) {
    return _sessions[modelKey] != null;
  }

  /// Get loaded models count
  int getLoadedModelsCount() {
    return _sessions.values.where((s) => s != null).length;
  }

  /// Dispose all resources
  void dispose() {
    print('🧹 Disposing CropAnalyzer resources...');
    _sessions.values.forEach((session) => session?.release());
    _sessions.clear();
    _isInitialized = false;
    print('✅ Resources disposed');
  }
}

/// Analysis result model
class AnalysisResult {
  final String cropType;
  final String cropDisplayName;
  final double confidence;
  final double? nitrogenLevel;
  final double? biomass;
  final String? error;

  AnalysisResult({
    this.cropType = 'unknown',
    this.cropDisplayName = 'Unknown',
    this.confidence = 0.0,
    this.nitrogenLevel,
    this.biomass,
    this.error,
  });

  bool get hasError => error != null;
  bool get isSuccessful => !hasError && cropType != 'unknown';

  /// Get nitrogen status
  String getNitrogenStatus() {
    if (nitrogenLevel == null) return 'Unknown';
    if (nitrogenLevel! < 2.0) return 'Low';
    if (nitrogenLevel! < 3.5) return 'Moderate';
    return 'High';
  }

  /// Get biomass status
  String getBiomassStatus() {
    if (biomass == null) return 'Unknown';
    if (biomass! < 50) return 'Low';
    if (biomass! < 100) return 'Moderate';
    return 'High';
  }

  @override
  String toString() {
    if (hasError) {
      return 'AnalysisResult(error: $error)';
    }
    return 'AnalysisResult(crop: $cropDisplayName, confidence: ${(confidence * 100).toStringAsFixed(1)}%, nitrogen: ${nitrogenLevel?.toStringAsFixed(2) ?? 'N/A'}, biomass: ${biomass?.toStringAsFixed(2) ?? 'N/A'})';
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'cropType': cropType,
      'cropDisplayName': cropDisplayName,
      'confidence': confidence,
      'nitrogenLevel': nitrogenLevel,
      'biomass': biomass,
      'error': error,
      'nitrogenStatus': getNitrogenStatus(),
      'biomassStatus': getBiomassStatus(),
    };
  }
}