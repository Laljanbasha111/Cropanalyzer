import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';
import '../../models/prediction_result_model.dart';

/// Service for managing ONNX crop models (replaces TFLite)
class CropModelService {
  static final CropModelService _instance = CropModelService._internal();
  static CropModelService get instance => _instance;

  CropModelService._internal();

  Map<String, OrtSession?> _sessions = {};
  bool _isLoaded = false;

  static const int _inputSize = 224;

  // Crop names mapping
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

  /// Check if model is loaded
  bool get isLoaded => _isLoaded;

  /// Load ONNX models
  Future<void> loadModel() async {
    if (_isLoaded) {
      print('⚠️ Models already loaded');
      return;
    }

    try {
      print('🤖 Loading ONNX models...');
      OrtEnv.instance.init();

      // Load Nitrogen models
      for (var crop in cropNames) {
        String fileName = cropNameMapping[crop]!;
        await _loadSingleModel(
          'nitrogen_$crop',
          'assets/models/nitrogen/nitrogen_${fileName}_resnet50_optimized.onnx',
        );
      }

      // Load Biomass models (9 crops - no pigeon_pea)
      List<String> biomassCrops = cropNames.where((c) => c != 'pigeon_pea').toList();
      for (var crop in biomassCrops) {
        await _loadSingleModel(
          'biomass_$crop',
          'assets/models/biomass/multimodal_biomass_${crop}_optimized.onnx',
        );
      }

      // Load Croptype model
      await _loadSingleModel('croptype', 'assets/models/croptype/best.onnx');

      _isLoaded = true;
      int loadedCount = _sessions.values.where((s) => s != null).length;
      print('✅ Loaded $loadedCount models successfully');
    } catch (e) {
      _isLoaded = false;
      print('❌ Error loading models: $e');
      throw Exception('Failed to load ONNX models: $e');
    }
  }

  Future<void> _loadSingleModel(String key, String assetPath) async {
    try {
      final modelBytes = await rootBundle.load(assetPath);
      final bytes = modelBytes.buffer.asUint8List();

      final sessionOptions = OrtSessionOptions();
      final session = OrtSession.fromBuffer(bytes, sessionOptions);

      _sessions[key] = session;
      print('  ✅ Loaded: $key');
    } catch (e) {
      print('  ❌ Failed to load $key: $e');
      _sessions[key] = null;
    }
  }

  /// Run prediction on image
  Future<PredictionResult> predict(
      img.Image image, {
        String? cropName,
      }) async {
    if (!_isLoaded) {
      throw Exception('Models not loaded. Call loadModel() first.');
    }

    try {
      print('🔍 Running prediction...');

      String detectedCrop = cropName ?? '';
      double confidence = 0.0;

      // Detect crop type if not provided
      if (cropName == null || cropName.isEmpty) {
        final cropResult = await _predictCropType(image);
        detectedCrop = cropResult['crop'];
        confidence = cropResult['confidence'];
      }

      // Predict nitrogen and biomass
      final nitrogen = await _predictNitrogen(image, detectedCrop);
      final biomass = await _predictBiomass(image, detectedCrop);

      print('✅ Prediction complete');
      print('   Crop: $detectedCrop');
      print('   Biomass: ${biomass?.toStringAsFixed(2) ?? 'N/A'} g/m²');
      print('   Nitrogen: ${nitrogen?.toStringAsFixed(2) ?? 'N/A'}%');

      return PredictionResult(
        predictedBiomass: biomass ?? 0.0,
        predictedNitrogen: nitrogen ?? 0.0,
        confidence: confidence,
        timestamp: DateTime.now(),
        cropName: detectedCrop,
      );
    } catch (e) {
      print('❌ Prediction error: $e');
      throw Exception('Prediction failed: $e');
    }
  }

  Future<Map<String, dynamic>> _predictCropType(img.Image image) async {
    final session = _sessions['croptype'];
    if (session == null) {
      return {'crop': 'unknown', 'confidence': 0.0};
    }

    try {
      final input = _preprocessImage(image);
      final inputOrt = OrtValueTensor.createTensorWithDataList(input, [1, 3, 224, 224]);
      final runOptions = OrtRunOptions();
      final inputs = {'images': inputOrt};
      final outputs = session.run(runOptions, inputs);

      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;

      List<double> probabilities;
      if (outputData[0] is List) {
        probabilities = (outputData[0] as List).cast<double>();
      } else {
        probabilities = outputData.cast<double>();
      }

      int maxIndex = 0;
      double maxValue = probabilities[0];
      for (int i = 1; i < probabilities.length; i++) {
        if (probabilities[i] > maxValue) {
          maxValue = probabilities[i];
          maxIndex = i;
        }
      }

      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      return {
        'crop': cropNames[maxIndex],
        'confidence': maxValue,
      };
    } catch (e) {
      print('❌ Crop type prediction error: $e');
      return {'crop': 'unknown', 'confidence': 0.0};
    }
  }

  Future<double?> _predictNitrogen(img.Image image, String cropType) async {
    final session = _sessions['nitrogen_$cropType'];
    if (session == null) return null;

    try {
      final input = _preprocessImage(image);
      final inputOrt = OrtValueTensor.createTensorWithDataList(input, [1, 3, 224, 224]);
      final runOptions = OrtRunOptions();
      final inputs = {'input': inputOrt};
      final outputs = session.run(runOptions, inputs);

      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;

      double nitrogenLevel;
      if (outputData[0] is List) {
        nitrogenLevel = (outputData[0] as List)[0] as double;
      } else {
        nitrogenLevel = outputData[0] as double;
      }

      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      return nitrogenLevel;
    } catch (e) {
      print('❌ Nitrogen prediction error: $e');
      return null;
    }
  }

  Future<double?> _predictBiomass(img.Image image, String cropType) async {
    final session = _sessions['biomass_$cropType'];
    if (session == null) return null;

    try {
      final input = _preprocessImage(image);
      final inputOrt = OrtValueTensor.createTensorWithDataList(input, [1, 3, 224, 224]);
      final runOptions = OrtRunOptions();
      final inputs = {'input': inputOrt};
      final outputs = session.run(runOptions, inputs);

      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;

      double biomassValue;
      if (outputData[0] is List) {
        biomassValue = (outputData[0] as List)[0] as double;
      } else {
        biomassValue = outputData[0] as double;
      }

      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      return biomassValue;
    } catch (e) {
      print('❌ Biomass prediction error: $e');
      return null;
    }
  }

  List<double> _preprocessImage(img.Image image) {
    final resized = img.copyResize(image, width: _inputSize, height: _inputSize);
    final List<double> input = [];

    // R channel
    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input.add(pixel.r / 255.0);
      }
    }

    // G channel
    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input.add(pixel.g / 255.0);
      }
    }

    // B channel
    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input.add(pixel.b / 255.0);
      }
    }

    return input;
  }

  /// Get model information
  Map<String, dynamic> getModelInfo() {
    int loadedCount = _sessions.values.where((s) => s != null).length;

    return {
      'loaded': _isLoaded,
      'total_models': 20,
      'loaded_models': loadedCount,
      'input_size': _inputSize,
      'available_crops': cropNames,
    };
  }

  /// Close all sessions
  void close() {
    _sessions.values.forEach((session) => session?.release());
    _sessions.clear();
    _isLoaded = false;
    print('✅ All model sessions closed');
  }
}

