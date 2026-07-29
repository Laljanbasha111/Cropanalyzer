class AnalysisModel {
  final String id;
  final String userId;
  final String cropType;
  final double healthScore;
  final double biomass;
  final bool hasDisease;
  final bool hasPest;
  final String notes;
  final String? location;
  final String? imageUrl;
  final DateTime date;
  final String? diseaseType;
  final String? pestType;
  final List<String>? recommendations;

  // ✅ NEW FIELDS ADDED
  final double nitrogenLevel;
  final double diseaseProbability;
  final double pestProbability;
  final DateTime createdAt;
  final DateTime updatedAt;

  AnalysisModel({
    required this.id,
    required this.userId,
    required this.cropType,
    required this.healthScore,
    this.biomass = 0.0,
    this.hasDisease = false,
    this.hasPest = false,
    this.notes = '',
    this.location,
    this.imageUrl,
    required this.date,
    this.diseaseType,
    this.pestType,
    this.recommendations,
    // ✅ NEW FIELDS
    this.nitrogenLevel = 0.0,
    this.diseaseProbability = 0.0,
    this.pestProbability = 0.0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AnalysisModel.fromMap(Map<String, dynamic> map) {
    return AnalysisModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      cropType: map['cropType'] ?? '',
      healthScore: (map['healthScore'] ?? 0.0).toDouble(),
      biomass: (map['biomass'] ?? 0.0).toDouble(),
      hasDisease: map['hasDisease'] ?? false,
      hasPest: map['hasPest'] ?? false,
      notes: map['notes'] ?? '',
      location: map['location'],
      imageUrl: map['imageUrl'],
      date: map['date'] != null
          ? DateTime.parse(map['date'])
          : DateTime.now(),
      diseaseType: map['diseaseType'],
      pestType: map['pestType'],
      recommendations: map['recommendations'] != null
          ? List<String>.from(map['recommendations'])
          : null,
      // ✅ NEW FIELDS
      nitrogenLevel: (map['nitrogenLevel'] ?? 0.0).toDouble(),
      diseaseProbability: (map['diseaseProbability'] ?? 0.0).toDouble(),
      pestProbability: (map['pestProbability'] ?? 0.0).toDouble(),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'cropType': cropType,
      'healthScore': healthScore,
      'biomass': biomass,
      'hasDisease': hasDisease,
      'hasPest': hasPest,
      'notes': notes,
      'location': location,
      'imageUrl': imageUrl,
      'date': date.toIso8601String(),
      'diseaseType': diseaseType,
      'pestType': pestType,
      'recommendations': recommendations,
      // ✅ NEW FIELDS
      'nitrogenLevel': nitrogenLevel,
      'diseaseProbability': diseaseProbability,
      'pestProbability': pestProbability,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  AnalysisModel copyWith({
    String? id,
    String? userId,
    String? cropType,
    double? healthScore,
    double? biomass,
    bool? hasDisease,
    bool? hasPest,
    String? notes,
    String? location,
    String? imageUrl,
    DateTime? date,
    String? diseaseType,
    String? pestType,
    List<String>? recommendations,
    double? nitrogenLevel,
    double? diseaseProbability,
    double? pestProbability,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AnalysisModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      cropType: cropType ?? this.cropType,
      healthScore: healthScore ?? this.healthScore,
      biomass: biomass ?? this.biomass,
      hasDisease: hasDisease ?? this.hasDisease,
      hasPest: hasPest ?? this.hasPest,
      notes: notes ?? this.notes,
      location: location ?? this.location,
      imageUrl: imageUrl ?? this.imageUrl,
      date: date ?? this.date,
      diseaseType: diseaseType ?? this.diseaseType,
      pestType: pestType ?? this.pestType,
      recommendations: recommendations ?? this.recommendations,
      nitrogenLevel: nitrogenLevel ?? this.nitrogenLevel,
      diseaseProbability: diseaseProbability ?? this.diseaseProbability,
      pestProbability: pestProbability ?? this.pestProbability,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}