import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class WeatherData {
  final double temperature;
  final double feelsLike;
  final String condition;
  final String description;
  final int humidity;
  final double windSpeed;
  final int pressure;
  final int uvIndex;
  final String location;
  final DateTime timestamp;
  final String icon;

  WeatherData({
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.description,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    required this.uvIndex,
    required this.location,
    required this.timestamp,
    required this.icon,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json, String locationName) {
    return WeatherData(
      temperature: WeatherService.kelvinToCelsius(json['main']['temp']),
      feelsLike: WeatherService.kelvinToCelsius(json['main']['feels_like']),
      condition: WeatherService.formatWeatherCondition(json['weather'][0]['main']),
      description: json['weather'][0]['description'],
      humidity: json['main']['humidity'],
      windSpeed: (json['wind']['speed'] as num).toDouble(),
      pressure: json['main']['pressure'],
      uvIndex: 0,
      location: locationName,
      timestamp: DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000),
      icon: json['weather'][0]['icon'],
    );
  }
}

class WeatherService {
  static const String _apiKey = 'YOUR_OPENWEATHERMAP_API_KEY';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const Duration _timeout = Duration(seconds: 10);

  // -----------------------------
  // Get current weather by coordinates
  // -----------------------------
  static Future<WeatherData?> getCurrentWeather(double lat, double lon) async {
    final url = Uri.parse('$_baseUrl/weather?lat=$lat&lon=$lon&appid=$_apiKey');
    try {
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final locationName = data['name'] ?? 'Unknown Location';
        return WeatherData.fromJson(data, locationName);
      } else {
        throw HttpException('Failed to fetch weather: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('No Internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      throw Exception('Error fetching weather: $e');
    }
  }

  // -----------------------------
  // Get weather by city name
  // -----------------------------
  static Future<WeatherData?> getWeatherByCity(String city) async {
    final url = Uri.parse('$_baseUrl/weather?q=$city&appid=$_apiKey');
    try {
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final locationName = data['name'] ?? city;
        return WeatherData.fromJson(data, locationName);
      } else {
        throw HttpException('Failed to fetch weather: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('No Internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      throw Exception('Error fetching weather: $e');
    }
  }

  // -----------------------------
  // Get weather forecast
  // -----------------------------
  static Future<List<WeatherData>> getForecast(double lat, double lon, int days) async {
    final url = Uri.parse('$_baseUrl/forecast?lat=$lat&lon=$lon&appid=$_apiKey');
    try {
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final locationName = data['city']['name'] ?? 'Unknown Location';
        final List<dynamic> list = data['list'];
        final forecasts = list.take(days).map((item) {
          return WeatherData(
            temperature: kelvinToCelsius(item['main']['temp']),
            feelsLike: kelvinToCelsius(item['main']['feels_like']),
            condition: formatWeatherCondition(item['weather'][0]['main']),
            description: item['weather'][0]['description'],
            humidity: item['main']['humidity'],
            windSpeed: (item['wind']['speed'] as num).toDouble(),
            pressure: item['main']['pressure'],
            uvIndex: 0,
            location: locationName,
            timestamp: DateTime.fromMillisecondsSinceEpoch((item['dt'] as int) * 1000),
            icon: item['weather'][0]['icon'],
          );
        }).toList();
        return forecasts;
      } else {
        throw HttpException('Failed to fetch forecast: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('No Internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      throw Exception('Error fetching forecast: $e');
    }
  }

  // -----------------------------
  // Get current location
  // -----------------------------
  static Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied');
    }

    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  // -----------------------------
  // Get weather for current location
  // -----------------------------
  static Future<WeatherData?> getWeatherForCurrentLocation() async {
    try {
      final position = await getCurrentLocation();
      final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      final city = placemarks.isNotEmpty ? placemarks.first.locality ?? 'Unknown' : 'Unknown';
      final weather = await getCurrentWeather(position.latitude, position.longitude);
      if (weather != null) {
        return WeatherData(
          temperature: weather.temperature,
          feelsLike: weather.feelsLike,
          condition: weather.condition,
          description: weather.description,
          humidity: weather.humidity,
          windSpeed: weather.windSpeed,
          pressure: weather.pressure,
          uvIndex: weather.uvIndex,
          location: city,
          timestamp: weather.timestamp,
          icon: weather.icon,
        );
      }
      return null;
    } catch (e) {
      throw Exception('Error fetching weather for current location: $e');
    }
  }

  // -----------------------------
  // Helper Methods
  // -----------------------------
  static double kelvinToCelsius(double kelvin) => kelvin - 273.15;

  static String formatWeatherCondition(String condition) {
    switch (condition.toLowerCase()) {
      case 'clear':
        return 'Clear Sky';
      case 'clouds':
        return 'Cloudy';
      case 'rain':
        return 'Rainy';
      case 'drizzle':
        return 'Drizzle';
      case 'thunderstorm':
        return 'Thunderstorm';
      case 'snow':
        return 'Snowy';
      case 'mist':
      case 'fog':
        return 'Foggy';
      default:
        return condition;
    }
  }

  static String getWeatherIcon(String condition) {
    final lower = condition.toLowerCase();
    if (lower.contains('sun') || lower.contains('clear')) return '☀️';
    if (lower.contains('cloud')) return '☁️';
    if (lower.contains('rain')) return '🌧️';
    if (lower.contains('storm') || lower.contains('thunder')) return '⛈️';
    if (lower.contains('snow')) return '❄️';
    if (lower.contains('fog') || lower.contains('mist')) return '🌫️';
    return '🌤️';
  }

  static WeatherData getMockWeatherData() {
    return WeatherData(
      temperature: 28.5,
      feelsLike: 30.0,
      condition: 'Sunny',
      description: 'Clear sky',
      humidity: 65,
      windSpeed: 12.5,
      pressure: 1013,
      uvIndex: 7,
      location: 'Mock City',
      timestamp: DateTime.now(),
      icon: '01d',
    );
  }
}