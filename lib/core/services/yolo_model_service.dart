import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';

enum ModelType {
  nitrogen,
  croptype,
  biomass,
}

class YoloModelService {
  // ONNX Sessions for each model
  OrtSession? _nitrogenSession;
  OrtSession? _croptypeSession;
  OrtSession? _biomassSession;

  // Labels for each model
  List<String> _nitrogenLabels = [];
  List<String> _croptypeLabels = [];
  List<String> _biomassLabels = [];

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // Singleton pattern
  static final YoloModelService _instance = YoloModelService._internal();
  factory YoloModelService() => _instance;
  YoloModelService._internal();

  /// Initialize all three ONNX models
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('⚠️ Models already initialized');
      return;
    }

    try {
      debugPrint('🔄 Initializing ONNX models...');
      OrtEnv.instance.init();

      // Load all three models in parallel
      await Future.wait([
        _loadModel('assets/models/croptype/best.onnx', ModelType.croptype),
        // Add nitrogen and biomass models if you have separate YOLO versions
      ]);

      // Load all labels in parallel
      await Future.wait([
        _loadLabels('assets/labels/nitrogen_labels.txt', ModelType.nitrogen),
        _loadLabels('assets/labels/croptype_labels.txt', ModelType.croptype),
        _loadLabels('assets/labels/biomass_labels.txt', ModelType.biomass),
      ]);

      _isInitialized = true;
      debugPrint('✅ All ONNX models initialized successfully');
      debugPrint('   📊 Nitrogen labels: ${_nitrogenLabels.length}');
      debugPrint('   📊 Croptype labels: ${_croptypeLabels.length}');
      debugPrint('   📊 Biomass labels: ${_biomassLabels.length}');
    } catch (e) {
      debugPrint('❌ Error initializing models: $e');
      _isInitialized = false;
      rethrow;
    }
  }

  /// Load a single ONNX model
  Future<void> _loadModel(String modelPath, ModelType type) async {
    try {
      final modelBytes = await rootBundle.load(modelPath);
      final bytes = modelBytes.buffer.asUint8List();

      final sessionOptions = OrtSessionOptions();
      final session = OrtSession.fromBuffer(bytes, sessionOptions);

      switch (type) {
        case ModelType.nitrogen:
          _nitrogenSession = session;
          debugPrint('✅ Nitrogen model loaded');
          break;
        case ModelType.croptype:
          _croptypeSession = session;
          debugPrint('✅ Croptype model loaded');
          break;
        case ModelType.biomass:
          _biomassSession = session;
          debugPrint('✅ Biomass model loaded');
          break;
      }
    } catch (e) {
      debugPrint('❌ Error loading ${type.name} model: $e');
      rethrow;
    }
  }

  /// Load labels for a specific model
  Future<void> _loadLabels(String labelPath, ModelType type) async {
    try {
      final labelsData = await rootBundle.loadString(labelPath);
      final labels = labelsData
          .split('\n')
          .map((label) => label.trim())
          .where((label) => label.isNotEmpty)
          .toList();

      switch (type) {
        case ModelType.nitrogen:
          _nitrogenLabels = labels;
          break;
        case ModelType.croptype:
          _croptypeLabels = labels;
          break;
        case ModelType.biomass:
          _biomassLabels = labels;
          break;
      }

      debugPrint('✅ ${type.name} labels loaded: ${labels.length}');
    } catch (e) {
      debugPrint('❌ Error loading ${type.name} labels: $e');
      // Don't rethrow - labels are optional
    }
  }

  /// Run inference on a specific model
  Future<Map<String, dynamic>> runInference(
      String imagePath,
      ModelType modelType,
      ) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      final startTime = DateTime.now();
      debugPrint('🔍 Running ${modelType.name} inference on: $imagePath');

      // Get the appropriate session and labels
      final session = _getSession(modelType);
      final labels = _getLabels(modelType);

      if (session == null) {
        throw Exception('${modelType.name} model not initialized');
      }

      // Preprocess image
      final inputImage = await _preprocessImage(imagePath);

      // Create input tensor
      final inputOrt = OrtValueTensor.createTensorWithDataList(
        inputImage,
        [1, 3, 640, 640], // YOLO input shape: [batch, channels, height, width]
      );

      // Run inference
      final runOptions = OrtRunOptions();
      final inputs = {'images': inputOrt};
      final outputs = session.run(runOptions, inputs);

      final inferenceTime = DateTime.now().difference(startTime).inMilliseconds;

      // Process results
      final outputTensor = outputs[0];
      final outputData = outputTensor?.value as List;
      final results = _processOutput(outputData, labels);

      // Release resources
      inputOrt.release();
      runOptions.release();
      outputs.forEach((element) => element?.release());

      debugPrint('✅ ${modelType.name} inference completed in ${inferenceTime}ms');
      if (results.isNotEmpty) {
        debugPrint('   Top prediction: ${results.first['label']} (${results.first['confidence'].toStringAsFixed(2)}%)');
      }

      return {
        'modelType': modelType.name,
        'predictions': results,
        'topPrediction': results.isNotEmpty ? results.first : null,
        'inferenceTime': inferenceTime,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('❌ Inference error for ${modelType.name}: $e');
      rethrow;
    }
  }

  /// Run all three models on a single image
  Future<Map<String, dynamic>> runAllModels(String imagePath) async {
    debugPrint('🚀 Running all models on: $imagePath');
    final startTime = DateTime.now();

    try {
      // Run all models in parallel for better performance
      final results = await Future.wait([
        runInference(imagePath, ModelType.nitrogen),
        runInference(imagePath, ModelType.croptype),
        runInference(imagePath, ModelType.biomass),
      ]);

      final totalTime = DateTime.now().difference(startTime).inMilliseconds;

      final analysisResults = {
        'nitrogen': results[0],
        'croptype': results[1],
        'biomass': results[2],
        'imagePath': imagePath,
        'totalInferenceTime': totalTime,
        'timestamp': DateTime.now().toIso8601String(),
      };

      debugPrint('✅ All models completed in ${totalTime}ms');

      return analysisResults;
    } catch (e) {
      debugPrint('❌ Error running all models: $e');
      rethrow;
    }
  }

  /// Preprocess image for ONNX model (640x640, normalized, CHW format)
  Future<List<double>> _preprocessImage(String imagePath) async {
    try {
      final imageFile = File(imagePath);
      final imageBytes = await imageFile.readAsBytes();
      img.Image? image = img.decodeImage(imageBytes);

      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Resize to 640x640 (YOLO standard input size)
      image = img.copyResize(
        image,
        width: 640,
        height: 640,
        interpolation: img.Interpolation.linear,
      );

      // Convert to CHW format (Channel, Height, Width) normalized [0, 1]
      final List<double> input = [];

      // R channel
      for (int y = 0; y < 640; y++) {
        for (int x = 0; x < 640; x++) {
          final pixel = image.getPixel(x, y);
          input.add(pixel.r / 255.0);
        }
      }

      // G channel
      for (int y = 0; y < 640; y++) {
        for (int x = 0; x < 640; x++) {
          final pixel = image.getPixel(x, y);
          input.add(pixel.g / 255.0);
        }
      }

      // B channel
      for (int y = 0; y < 640; y++) {
        for (int x = 0; x < 640; x++) {
          final pixel = image.getPixel(x, y);
          input.add(pixel.b / 255.0);
        }
      }

      return input;
    } catch (e) {
      debugPrint('❌ Error preprocessing image: $e');
      rethrow;
    }
  }

  /// Process model output and return sorted predictions
  List<Map<String, dynamic>> _processOutput(
      dynamic output,
      List<String> labels,
      ) {
    List<Map<String, dynamic>> results = [];

    // Flatten output if nested
    List<double> flatOutput = [];
    if (output is List) {
      flatOutput = _flattenOutput(output);
    }

    final maxLength = flatOutput.length < labels.length
        ? flatOutput.length
        : labels.length;

    for (int i = 0; i < maxLength; i++) {
      final confidence = flatOutput[i] * 100;
      results.add({
        'label': labels[i],
        'confidence': confidence.clamp(0.0, 100.0),
        'index': i,
      });
    }

    // Sort by confidence (highest first)
    results.sort((a, b) =>
        (b['confidence'] as double).compareTo(a['confidence'] as double)
    );

    return results;
  }

  /// Flatten nested output to 1D list
  List<double> _flattenOutput(dynamic output) {
    if (output is List<double>) {
      return output;
    }

    if (output is List) {
      List<double> result = [];
      for (var item in output) {
        if (item is double) {
          result.add(item);
        } else if (item is List) {
          result.addAll(_flattenOutput(item));
        }
      }
      return result;
    }

    return [output as double];
  }

  /// Get session for specific model type
  OrtSession? _getSession(ModelType type) {
    switch (type) {
      case ModelType.nitrogen:
        return _nitrogenSession;
      case ModelType.croptype:
        return _croptypeSession;
      case ModelType.biomass:
        return _biomassSession;
    }
  }

  /// Get labels for specific model type
  List<String> _getLabels(ModelType type) {
    switch (type) {
      case ModelType.nitrogen:
        return _nitrogenLabels;
      case ModelType.croptype:
        return _croptypeLabels;
      case ModelType.biomass:
        return _biomassLabels;
    }
  }

  /// Get model info
  Map<String, dynamic> getModelInfo(ModelType type) {
    final session = _getSession(type);
    if (session == null) {
      return {'error': 'Model not loaded'};
    }

    return {
      'modelType': type.name,
      'inputShape': '[1, 3, 640, 640]',
      'labelsCount': _getLabels(type).length,
    };
  }

  /// Dispose all models and free resources
  void dispose() {
    debugPrint('🗑️ Disposing ONNX models...');

    _nitrogenSession?.release();
    _croptypeSession?.release();
    _biomassSession?.release();

    _nitrogenSession = null;
    _croptypeSession = null;
    _biomassSession = null;

    _nitrogenLabels.clear();
    _croptypeLabels.clear();
    _biomassLabels.clear();

    _isInitialized = false;

    debugPrint('✅ ONNX models disposed');
  }
}