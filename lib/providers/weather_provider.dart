import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// WeatherModel represents weather data for current or forecasted conditions.
class WeatherModel {
  final String condition;
  final String description;
  final double temperature;
  final double humidity;
  final double windSpeed;
  final double precipitation;
  final double uvIndex;
  final double visibility;
  final double pressure;
  final DateTime sunrise;
  final DateTime sunset;
  final DateTime date;

  WeatherModel({
    required this.condition,
    required this.description,
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
    required this.uvIndex,
    required this.visibility,
    required this.pressure,
    required this.sunrise,
    required this.sunset,
    required this.date,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      condition: json['weather'][0]['main'] ?? '',
      description: json['weather'][0]['description'] ?? '',
      temperature: (json['main']['temp'] ?? 0).toDouble(),
      humidity: (json['main']['humidity'] ?? 0).toDouble(),
      windSpeed: (json['wind']['speed'] ?? 0).toDouble(),
      precipitation: (json['rain'] != null ? json['rain']['1h'] ?? 0 : 0).toDouble(),
      uvIndex: (json['uvi'] ?? 0).toDouble(),
      visibility: (json['visibility'] ?? 0).toDouble(),
      pressure: (json['main']['pressure'] ?? 0).toDouble(),
      sunrise: DateTime.fromMillisecondsSinceEpoch((json['sys']['sunrise'] ?? 0) * 1000, isUtc: true),
      sunset: DateTime.fromMillisecondsSinceEpoch((json['sys']['sunset'] ?? 0) * 1000, isUtc: true),
      date: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'condition': condition,
      'description': description,
      'temperature': temperature,
      'humidity': humidity,
      'windSpeed': windSpeed,
      'precipitation': precipitation,
      'uvIndex': uvIndex,
      'visibility': visibility,
      'pressure': pressure,
      'sunrise': sunrise.toIso8601String(),
      'sunset': sunset.toIso8601String(),
      'date': date.toIso8601String(),
    };
  }

  factory WeatherModel.fromMap(Map<String, dynamic> map) {
    return WeatherModel(
      condition: map['condition'],
      description: map['description'],
      temperature: map['temperature'],
      humidity: map['humidity'],
      windSpeed: map['windSpeed'],
      precipitation: map['precipitation'],
      uvIndex: map['uvIndex'],
      visibility: map['visibility'],
      pressure: map['pressure'],
      sunrise: DateTime.parse(map['sunrise']),
      sunset: DateTime.parse(map['sunset']),
      date: DateTime.parse(map['date']),
    );
  }
}

/// WeatherProvider manages weather data, location, caching, and API integration.
class WeatherProvider extends ChangeNotifier {
  static const String _apiKey = 'YOUR_OPENWEATHERMAP_API_KEY';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String _cacheKey = 'cached_weather_data';

  bool _isLoading = false;
  String? _error;
  WeatherModel? _currentWeather;
  List<WeatherModel> _forecast = [];
  String _location = '';
  DateTime? _lastUpdated;
  bool _useCelsius = true;
  List<String> _savedLocations = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  WeatherModel? get currentWeather => _currentWeather;
  List<WeatherModel> get forecast => List.unmodifiable(_forecast);
  String get location => _location;
  DateTime? get lastUpdated => _lastUpdated;
  bool get hasWeatherData => _currentWeather != null;
  double get temperature => _currentWeather?.temperature ?? 0;
  double get humidity => _currentWeather?.humidity ?? 0;
  double get windSpeed => _currentWeather?.windSpeed ?? 0;
  String get weatherCondition => _currentWeather?.condition ?? '';
  String get weatherIcon => getWeatherIcon(_currentWeather?.condition ?? '');

  /// Initialize weather provider.
  Future<void> initialize() async {
    _setLoading(true);
    try {
      await loadCachedWeather();
      await getCurrentLocation();
      await fetchWeather();
      _error = null;
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch weather for current location.
  Future<void> fetchWeather() async {
    if (_location.isEmpty) {
      await getCurrentLocation();
    }
    final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    await fetchWeatherByLocation(position.latitude, position.longitude);
  }

  /// Fetch weather by coordinates.
  Future<void> fetchWeatherByLocation(double lat, double lon) async {
    _setLoading(true);
    try {
      final url = Uri.parse('$_baseUrl/weather?lat=$lat&lon=$lon&appid=$_apiKey&units=metric');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _currentWeather = WeatherModel.fromJson(data);
        _location = await _getCityNameFromCoordinates(lat, lon);
        _lastUpdated = DateTime.now();
        await fetchForecast(7);
        await cacheWeatherData();
        _error = null;
      } else {
        throw Exception('Failed to fetch weather data');
      }
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch weather by city name.
  Future<void> fetchWeatherByCity(String city) async {
    _setLoading(true);
    try {
      final url = Uri.parse('$_baseUrl/weather?q=$city&appid=$_apiKey&units=metric');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _currentWeather = WeatherModel.fromJson(data);
        _location = city;
        _lastUpdated = DateTime.now();
        await fetchForecast(7);
        await cacheWeatherData();
        _error = null;
      } else {
        throw Exception('City not found');
      }
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch 7-day forecast.
  Future<void> fetchForecast(int days) async {
    try {
      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final url = Uri.parse('$_baseUrl/onecall?lat=${position.latitude}&lon=${position.longitude}&exclude=minutely,hourly,alerts&appid=$_apiKey&units=metric');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _forecast = _parseForecastData(data);
      }
    } catch (e) {
      log('Forecast fetch error: $e');
    }
  }

  /// Get current location.
  Future<void> getCurrentLocation() async {
    final permission = await _checkLocationPermission();
    if (!permission) {
      await _requestLocationPermission();
    }
    final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    _location = await _getCityNameFromCoordinates(position.latitude, position.longitude);
  }

  /// Refresh weather data.
  Future<void> refreshWeather() async {
    await fetchWeather();
  }

  /// Toggle temperature unit.
  void toggleTemperatureUnit() {
    _useCelsius = !_useCelsius;
    if (_currentWeather != null) {
      final temp = _convertTemperature(_currentWeather!.temperature, _useCelsius);
      _currentWeather = WeatherModel(
        condition: _currentWeather!.condition,
        description: _currentWeather!.description,
        temperature: temp,
        humidity: _currentWeather!.humidity,
        windSpeed: _currentWeather!.windSpeed,
        precipitation: _currentWeather!.precipitation,
        uvIndex: _currentWeather!.uvIndex,
        visibility: _currentWeather!.visibility,
        pressure: _currentWeather!.pressure,
        sunrise: _currentWeather!.sunrise,
        sunset: _currentWeather!.sunset,
        date: _currentWeather!.date,
      );
    }
    notifyListeners();
  }

  /// Cache weather data locally.
  Future<void> cacheWeatherData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'currentWeather': _currentWeather?.toMap(),
      'forecast': _forecast.map((f) => f.toMap()).toList(),
      'location': _location,
      'lastUpdated': _lastUpdated?.toIso8601String(),
    };
    await prefs.setString(_cacheKey, jsonEncode(data));
  }

  /// Load cached weather data.
  Future<void> loadCachedWeather() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_cacheKey);
    if (jsonString != null) {
      final data = jsonDecode(jsonString);
      _currentWeather = WeatherModel.fromMap(Map<String, dynamic>.from(data['currentWeather']));
      _forecast = (data['forecast'] as List)
          .map((f) => WeatherModel.fromMap(Map<String, dynamic>.from(f)))
          .toList();
      _location = data['location'];
      _lastUpdated = DateTime.parse(data['lastUpdated']);
      notifyListeners();
    }
  }

  /// Clear cached weather data.
  Future<void> clearWeatherCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    _currentWeather = null;
    _forecast.clear();
    _location = '';
    _lastUpdated = null;
    notifyListeners();
  }

  /// Get weather icon based on condition.
  String getWeatherIcon(String condition) {
    switch (condition.toLowerCase()) {
      case 'clear':
      case 'sunny':
        return '☀️';
      case 'clouds':
      case 'cloudy':
        return '☁️';
      case 'rain':
      case 'drizzle':
        return '🌧️';
      case 'thunderstorm':
        return '⛈️';
      case 'snow':
        return '❄️';
      case 'mist':
      case 'fog':
        return '🌫️';
      default:
        return '🌤️';
    }
  }

  /// Get farming advice based on weather.
  String getWeatherAdvice() {
    if (_currentWeather == null) return 'No weather data available.';
    final condition = _currentWeather!.condition.toLowerCase();
    if (condition.contains('rain')) {
      return 'Rain expected. Avoid irrigation today.';
    } else if (condition.contains('clear') || condition.contains('sunny')) {
      return 'Good day for field work and irrigation.';
    } else if (condition.contains('cloud')) {
      return 'Cloudy skies. Monitor for possible rain.';
    } else if (condition.contains('storm')) {
      return 'Storm warning. Secure equipment and stay indoors.';
    } else if (condition.contains('snow')) {
      return 'Cold conditions. Protect sensitive crops.';
    }
    return 'Weather is stable. Proceed with normal farming activities.';
  }

  /// Parse forecast data.
  List<WeatherModel> _parseForecastData(Map<String, dynamic> json) {
    final List<WeatherModel> forecastList = [];
    if (json['daily'] != null) {
      for (var day in json['daily']) {
        forecastList.add(WeatherModel(
          condition: day['weather'][0]['main'],
          description: day['weather'][0]['description'],
          temperature: (day['temp']['day'] ?? 0).toDouble(),
          humidity: (day['humidity'] ?? 0).toDouble(),
          windSpeed: (day['wind_speed'] ?? 0).toDouble(),
          precipitation: (day['rain'] ?? 0).toDouble(),
          uvIndex: (day['uvi'] ?? 0).toDouble(),
          visibility: 0,
          pressure: (day['pressure'] ?? 0).toDouble(),
          sunrise: DateTime.fromMillisecondsSinceEpoch(day['sunrise'] * 1000, isUtc: true),
          sunset: DateTime.fromMillisecondsSinceEpoch(day['sunset'] * 1000, isUtc: true),
          date: DateTime.fromMillisecondsSinceEpoch(day['dt'] * 1000, isUtc: true),
        ));
      }
    }
    return forecastList;
  }

  /// Convert temperature between Celsius and Fahrenheit.
  double _convertTemperature(double temp, bool toCelsius) {
    return toCelsius ? (temp - 32) * 5 / 9 : (temp * 9 / 5) + 32;
  }

  /// Get city name from coordinates.
  Future<String> _getCityNameFromCoordinates(double lat, double lon) async {
    final placemarks = await placemarkFromCoordinates(lat, lon);
    if (placemarks.isNotEmpty) {
      return placemarks.first.locality ?? 'Unknown';
    }
    return 'Unknown';
  }

  /// Check location permission.
  Future<bool> _checkLocationPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  /// Request location permission.
  Future<void> _requestLocationPermission() async {
    await Geolocator.requestPermission();
  }

  /// Set loading state.
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Handle errors.
  void _handleError(dynamic error) {
    _error = error.toString();
    log('WeatherProvider Error: $_error');
    _isLoading = false;
    notifyListeners();
  }
}