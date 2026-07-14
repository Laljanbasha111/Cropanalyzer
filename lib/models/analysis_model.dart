class WeatherForecast {
  final DateTime date;
  final double minTemp;
  final double maxTemp;
  final String condition;
  final double rainProbability;

  WeatherForecast({
    required this.date,
    required this.minTemp,
    required this.maxTemp,
    required this.condition,
    required this.rainProbability,
  });

  factory WeatherForecast.fromJson(Map<String, dynamic> json) => WeatherForecast(
    date: DateTime.parse(json['date']),
    minTemp: (json['minTemp'] ?? 0).toDouble(),
    maxTemp: (json['maxTemp'] ?? 0).toDouble(),
    condition: json['condition'] ?? '',
    rainProbability: (json['rainProbability'] ?? 0).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'minTemp': minTemp,
    'maxTemp': maxTemp,
    'condition': condition,
    'rainProbability': rainProbability,
  };

  WeatherForecast copyWith({
    DateTime? date,
    double? minTemp,
    double? maxTemp,
    String? condition,
    double? rainProbability,
  }) =>
      WeatherForecast(
        date: date ?? this.date,
        minTemp: minTemp ?? this.minTemp,
        maxTemp: maxTemp ?? this.maxTemp,
        condition: condition ?? this.condition,
        rainProbability: rainProbability ?? this.rainProbability,
      );

  @override
  String toString() => 'WeatherForecast(date: $date, condition: $condition)';
}

class WeatherModel {
  final String id;
  final String location;
  final double latitude;
  final double longitude;
  final double temperature;
  final double humidity;
  final double rainfall;
  final double windSpeed;
  final String weatherCondition;
  final String description;
  final DateTime timestamp;
  final List<WeatherForecast>? forecast;

  WeatherModel({
    required this.id,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.temperature,
    required this.humidity,
    required this.rainfall,
    required this.windSpeed,
    required this.weatherCondition,
    required this.description,
    required this.timestamp,
    this.forecast,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) => WeatherModel(
    id: json['id'] ?? '',
    location: json['location'] ?? '',
    latitude: (json['latitude'] ?? 0).toDouble(),
    longitude: (json['longitude'] ?? 0).toDouble(),
    temperature: (json['temperature'] ?? 0).toDouble(),
    humidity: (json['humidity'] ?? 0).toDouble(),
    rainfall: (json['rainfall'] ?? 0).toDouble(),
    windSpeed: (json['windSpeed'] ?? 0).toDouble(),
    weatherCondition: json['weatherCondition'] ?? '',
    description: json['description'] ?? '',
    timestamp: DateTime.parse(json['timestamp']),
    forecast: json['forecast'] != null
        ? (json['forecast'] as List)
        .map((e) => WeatherForecast.fromJson(e))
        .toList()
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'location': location,
    'latitude': latitude,
    'longitude': longitude,
    'temperature': temperature,
    'humidity': humidity,
    'rainfall': rainfall,
    'windSpeed': windSpeed,
    'weatherCondition': weatherCondition,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
    'forecast': forecast?.map((e) => e.toJson()).toList(),
  };

  WeatherModel copyWith({
    String? id,
    String? location,
    double? latitude,
    double? longitude,
    double? temperature,
    double? humidity,
    double? rainfall,
    double? windSpeed,
    String? weatherCondition,
    String? description,
    DateTime? timestamp,
    List<WeatherForecast>? forecast,
  }) =>
      WeatherModel(
        id: id ?? this.id,
        location: location ?? this.location,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        temperature: temperature ?? this.temperature,
        humidity: humidity ?? this.humidity,
        rainfall: rainfall ?? this.rainfall,
        windSpeed: windSpeed ?? this.windSpeed,
        weatherCondition: weatherCondition ?? this.weatherCondition,
        description: description ?? this.description,
        timestamp: timestamp ?? this.timestamp,
        forecast: forecast ?? this.forecast,
      );

  @override
  String toString() => 'WeatherModel(id: $id, location: $location, condition: $weatherCondition)';
}