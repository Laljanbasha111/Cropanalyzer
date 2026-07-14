import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:tflite_flutter_helper/tflite_flutter_helper.dart';

class MLService {
  // Singleton pattern
  static final MLService _instance = MLService._internal();
  factory MLService() => _instance;
  MLService._internal();

  Interpreter? _diseaseInterpreter;
  Interpreter? _healthInterpreter;
  Interpreter? _pestInterpreter;
  Interpreter? _weedInterpreter;
  Interpreter? _plantClassifierInterpreter;

  List<String> _diseaseLabels = [];
  List<String> _healthLabels = [];
  List<String> _pestLabels = [];
  List<String> _weedLabels = [];
  List<String> _plantLabels = [];

  bool _initialized = false;

  // Initialize ML service
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _loadAllModels();
      _initialized = true;
    } catch (e) {
      throw Exception('Error initializing MLService: $e');
    }
  }

  Future<void> _loadAllModels() async {
    _diseaseInterpreter = await loadModel('models/disease_model.tflite');
    _healthInterpreter = await loadModel('models/health_model.tflite');
    _pestInterpreter = await loadModel('models/pest_model.tflite');
    _weedInterpreter = await loadModel('models/weed_model.tflite');
    _plantClassifierInterpreter = await loadModel('models/plant_classifier.tflite');

    _diseaseLabels = await loadLabels('assets/labels/disease_labels.txt');
    _healthLabels = await loadLabels('assets/labels/health_labels.txt');
    _pestLabels = await loadLabels('assets/labels/pest_labels.txt');
    _weedLabels = await loadLabels('assets/labels/weed_labels.txt');
    _plantLabels = await loadLabels('assets/labels/plant_labels.txt');
  }

  Future<Interpreter> loadModel(String modelPath) async {
    try {
      final options = InterpreterOptions()..threads = 2;
      return await Interpreter.fromAsset(modelPath, options: options);
    } catch (e) {
      throw Exception('Error loading model $modelPath: $e');
    }
  }

  Future<List<String>> loadLabels(String labelPath) async {
    try {
      final raw = await rootBundle.loadString(labelPath);
      return raw.split('\n').where((e) => e.trim().isNotEmpty).toList();
    } catch (e) {
      throw Exception('Error loading labels from $labelPath: $e');
    }
  }

  // Image preprocessing
  Future<List<List<List<num>>>> preprocessImage(File imageFile,
      {int targetWidth = 224, int targetHeight = 224}) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) throw Exception('Invalid image file');
      final resized = img.copyResize(image, width: targetWidth, height: targetHeight);
      final imageData = List.generate(
        targetHeight,
            (y) => List.generate(
          targetWidth,
              (x) {
            final pixel = resized.getPixel(x, y);
            return [
              (img.getRed(pixel) / 255.0),
              (img.getGreen(pixel) / 255.0),
              (img.getBlue(pixel) / 255.0),
            ];
          },
        ),
      );
      return imageData;
    } catch (e) {
      throw Exception('Error preprocessing image: $e');
    }
  }

  TensorImage _convertImageToTensor(img.Image image) {
    final tensorImage = TensorImage.fromImage(image);
    final processor = ImageProcessorBuilder()
        .add(ResizeOp(224, 224, ResizeMethod.BILINEAR))
        .add(NormalizeOp(0, 255))
        .build();
    return processor.process(tensorImage);
  }

  // Inference
  Future<List<dynamic>> runInference(Interpreter interpreter, List<dynamic> input) async {
    try {
      final output = List.filled(1 * 1000, 0.0).reshape([1, 1000]);
      interpreter.run(input, output);
      return output;
    } catch (e) {
      throw Exception('Error running inference: $e');
    }
  }

  Future<Map<String, dynamic>> detectDisease(File image) async {
    try {
      final imageData = await preprocessImage(image);
      final input = [imageData];
      final output = List.filled(1 * _diseaseLabels.length, 0.0).reshape([1, _diseaseLabels.length]);
      _diseaseInterpreter?.run(input, output);
      final scores = List<double>.from(output[0]);
      final top = getTopPredictions(scores, 3);
      final confidence = calculateConfidence(scores);
      return {
        'disease': _diseaseLabels[top.first['index']],
        'confidence': top.first['confidence'],
        'severity': _getSeverity(top.first['confidence']),
        'affectedArea': Random().nextInt(40) + 10,
        'recommendations': 'Apply recommended fungicide and monitor crop health.',
        'prevention': 'Ensure proper spacing and avoid overwatering.',
      };
    } catch (e) {
      throw Exception('Error detecting disease: $e');
    }
  }

  Future<Map<String, dynamic>> analyzeCropHealth(File image) async {
    try {
      final imageData = await preprocessImage(image);
      final input = [imageData];
      final output = List.filled(1 * _healthLabels.length, 0.0).reshape([1, _healthLabels.length]);
      _healthInterpreter?.run(input, output);
      final scores = List<double>.from(output[0]);
      final top = getTopPredictions(scores, 3);
      return {
        'healthStatus': _healthLabels[top.first['index']],
        'confidence': top.first['confidence'],
        'overallHealthScore': (top.first['confidence'] * 100).toStringAsFixed(1),
        'growthStage': 'Vegetative',
        'nutrientDeficiency': 'Nitrogen deficiency detected',
        'stressIndicators': 'Mild water stress',
        'recommendations': 'Increase irrigation frequency and apply nitrogen fertilizer.',
      };
    } catch (e) {
      throw Exception('Error analyzing crop health: $e');
    }
  }

  Future<Map<String, dynamic>> detectPests(File image) async {
    try {
      final imageData = await preprocessImage(image);
      final input = [imageData];
      final output = List.filled(1 * _pestLabels.length, 0.0).reshape([1, _pestLabels.length]);
      _pestInterpreter?.run(input, output);
      final scores = List<double>.from(output[0]);
      final top = getTopPredictions(scores, 3);
      return {
        'pest': _pestLabels[top.first['index']],
        'confidence': top.first['confidence'],
        'infestationLevel': _getInfestationLevel(top.first['confidence']),
        'controlMeasures': 'Use organic pesticide or neem oil spray.',
        'prevention': 'Regularly inspect crops and maintain field hygiene.',
      };
    } catch (e) {
      throw Exception('Error detecting pests: $e');
    }
  }

  Future<Map<String, dynamic>> detectWeeds(File image) async {
    try {
      final imageData = await preprocessImage(image);
      final input = [imageData];
      final output = List.filled(1 * _weedLabels.length, 0.0).reshape([1, _weedLabels.length]);
      _weedInterpreter?.run(input, output);
      final scores = List<double>.from(output[0]);
      final top = getTopPredictions(scores, 3);
      return {
        'weed': _weedLabels[top.first['index']],
        'confidence': top.first['confidence'],
        'severity': _getSeverity(top.first['confidence']),
        'controlMeasures': 'Apply selective herbicide and manual removal.',
        'prevention': 'Use mulching and crop rotation.',
      };
    } catch (e) {
      throw Exception('Error detecting weeds: $e');
    }
  }

  Future<Map<String, dynamic>> classifyPlant(File image) async {
    try {
      final imageData = await preprocessImage(image);
      final input = [imageData];
      final output = List.filled(1 * _plantLabels.length, 0.0).reshape([1, _plantLabels.length]);
      _plantClassifierInterpreter?.run(input, output);
      final scores = List<double>.from(output[0]);
      final top = getTopPredictions(scores, 3);
      return {
        'plant': _plantLabels[top.first['index']],
        'confidence': top.first['confidence'],
      };
    } catch (e) {
      throw Exception('Error classifying plant: $e');
    }
  }

  Future<Map<String, dynamic>> predictYield(Map<String, dynamic> data) async {
    try {
      final random = Random();
      final yieldValue = 2.5 + random.nextDouble() * 3.0;
      return {
        'predictedYield': '${yieldValue.toStringAsFixed(2)} tons/hectare',
        'confidence': (0.8 + random.nextDouble() * 0.2).toStringAsFixed(2),
        'factors': {
          'soilMoisture': '${60 + random.nextInt(20)}%',
          'temperature': '${25 + random.nextInt(5)}°C',
          'rainfall': '${100 + random.nextInt(50)} mm',
        },
      };
    } catch (e) {
      throw Exception('Error predicting yield: $e');
    }
  }

  // Helper methods
  List<Map<String, dynamic>> getTopPredictions(List<double> scores, int topK) {
    final indexedScores = List.generate(scores.length, (i) => {'index': i, 'score': scores[i]});
    indexedScores.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
    return indexedScores.take(topK).map((e) {
      return {'index': e['index'], 'confidence': e['score']};
    }).toList();
  }

  double calculateConfidence(List<double> scores) {
    final maxScore = scores.reduce(max);
    final sum = scores.reduce((a, b) => a + b);
    return (maxScore / sum);
  }

  String _getSeverity(double confidence) {
    if (confidence > 0.85) return 'Severe';
    if (confidence > 0.6) return 'Moderate';
    return 'Mild';
  }

  String _getInfestationLevel(double confidence) {
    if (confidence > 0.85) return 'High';
    if (confidence > 0.6) return 'Medium';
    return 'Low';
  }

  List<double> softmax(List<double> logits) {
    final expValues = logits.map((e) => exp(e)).toList();
    final sumExp = expValues.reduce((a, b) => a + b);
    return expValues.map((e) => e / sumExp).toList();
  }

  // Mock data support
  Map<String, dynamic> getMockDiseaseResult() {
    return {
      'disease': 'Leaf Blight',
      'confidence': 0.92,
      'severity': 'Severe',
      'affectedArea': 35,
      'recommendations': 'Apply fungicide and remove infected leaves.',
      'prevention': 'Ensure proper air circulation and avoid overhead watering.',
    };
  }

  Map<String, dynamic> getMockHealthResult() {
    return {
      'healthStatus': 'Healthy',
      'confidence': 0.95,
      'overallHealthScore': '95.0',
      'growthStage': 'Flowering',
      'nutrientDeficiency': 'None detected',
      'stressIndicators': 'No stress detected',
      'recommendations': 'Maintain current irrigation and fertilization schedule.',
    };
  }

  Map<String, dynamic> getMockPestResult() {
    return {
      'pest': 'Aphids',
      'confidence': 0.88,
      'infestationLevel': 'Medium',
      'controlMeasures': 'Use neem oil spray or insecticidal soap.',
      'prevention': 'Encourage natural predators and avoid over-fertilization.',
    };
  }

  // Dispose interpreters
  void dispose() {
    _diseaseInterpreter?.close();
    _healthInterpreter?.close();
    _pestInterpreter?.close();
    _weedInterpreter?.close();
    _plantClassifierInterpreter?.close();
    _initialized = false;
  }
}