/// Represents the result of a crop biomass/nitrogen prediction
class PredictionResult {
  final double predictedBiomass;
  final double predictedNitrogen;
  final double confidence;
  final DateTime timestamp;
  final String? cropName;
  final String? imagePath;

  PredictionResult({
    required this.predictedBiomass,
    required this.predictedNitrogen,
    required this.confidence,
    required this.timestamp,
    this.cropName,
    this.imagePath,
  });

  // ===========================
  // FORMATTED GETTERS
  // ===========================

  String get formattedBiomass =>
      '${predictedBiomass.toStringAsFixed(2)} g/m²';

  String get formattedNitrogen =>
      '${predictedNitrogen.toStringAsFixed(2)} %';

  String get formattedConfidence =>
      '${(confidence * 100).toStringAsFixed(1)}%';

  String get formattedTimestamp {
    final d = timestamp.day.toString().padLeft(2, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final y = timestamp.year;

    final h = timestamp.hour.toString().padLeft(2, '0');
    final min = timestamp.minute.toString().padLeft(2, '0');

    return '$d/$m/$y  $h:$min';
  }

  // ===========================
  // ACCURACY METHODS
  // ===========================

  double calculateBiomassAccuracy(double actualBiomass) {
    if (actualBiomass == 0) return 0;

    final difference = (predictedBiomass - actualBiomass).abs();

    final accuracy = (1 - (difference / actualBiomass)) * 100;

    return accuracy.clamp(0, 100);
  }

  double calculateNitrogenAccuracy(double actualNitrogen) {
    if (actualNitrogen == 0) return 0;

    final difference = (predictedNitrogen - actualNitrogen).abs();

    final accuracy = (1 - (difference / actualNitrogen)) * 100;

    return accuracy.clamp(0, 100);
  }

  double calculateOverallAccuracy(
      double actualBiomass,
      double actualNitrogen,
      ) {
    return (calculateBiomassAccuracy(actualBiomass) +
        calculateNitrogenAccuracy(actualNitrogen)) /
        2;
  }

  double getBiomassError(double actualBiomass) {
    if (actualBiomass == 0) return 0;

    return ((predictedBiomass - actualBiomass).abs() /
        actualBiomass) *
        100;
  }

  double getNitrogenError(double actualNitrogen) {
    if (actualNitrogen == 0) return 0;

    return ((predictedNitrogen - actualNitrogen).abs() /
        actualNitrogen) *
        100;
  }

  bool isGoodPrediction(
      double actualBiomass,
      double actualNitrogen,
      ) {
    return calculateOverallAccuracy(
      actualBiomass,
      actualNitrogen,
    ) >=
        80;
  }

  // ===========================
  // JSON
  // ===========================

  Map<String, dynamic> toJson() {
    return {
      'predicted_biomass': predictedBiomass,
      'predicted_nitrogen': predictedNitrogen,
      'confidence': confidence,
      'timestamp': timestamp.toIso8601String(),
      'crop_name': cropName,
      'image_path': imagePath,
    };
  }

  factory PredictionResult.fromJson(
      Map<String, dynamic> json,
      ) {
    return PredictionResult(
      predictedBiomass:
      (json['predicted_biomass'] as num).toDouble(),
      predictedNitrogen:
      (json['predicted_nitrogen'] as num).toDouble(),
      confidence:
      (json['confidence'] as num).toDouble(),
      timestamp:
      DateTime.parse(json['timestamp'] as String),
      cropName: json['crop_name'] as String?,
      imagePath: json['image_path'] as String?,
    );
  }

  PredictionResult copyWith({
    double? predictedBiomass,
    double? predictedNitrogen,
    double? confidence,
    DateTime? timestamp,
    String? cropName,
    String? imagePath,
  }) {
    return PredictionResult(
      predictedBiomass:
      predictedBiomass ?? this.predictedBiomass,
      predictedNitrogen:
      predictedNitrogen ?? this.predictedNitrogen,
      confidence:
      confidence ?? this.confidence,
      timestamp:
      timestamp ?? this.timestamp,
      cropName:
      cropName ?? this.cropName,
      imagePath:
      imagePath ?? this.imagePath,
    );
  }

  @override
  String toString() {
    return 'PredictionResult('
        'crop: $cropName, '
        'biomass: $formattedBiomass, '
        'nitrogen: $formattedNitrogen, '
        'confidence: $formattedConfidence'
        ')';
  }
}