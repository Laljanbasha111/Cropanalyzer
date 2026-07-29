import 'dart:async';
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

  // 🆕 Parse WeatherAPI.com JSON - WITH NULL SAFETY ✅
  factory WeatherData.fromWeatherApiJson(Map<String, dynamic> json) {
    final current = json['current'] ?? {};
    final location = json['location'] ?? {};
    final condition = current['condition'] ?? {};

    return WeatherData(
      temperature: ((current['temp_c'] ?? 0) as num).toDouble(),
      feelsLike: ((current['feelslike_c'] ?? 0) as num).toDouble(),
      condition: condition['text'] ?? 'Unknown',
      description: condition['text'] ?? 'Unknown',
      humidity: current['humidity'] ?? 0,
      windSpeed: ((current['wind_kph'] ?? 0) as num).toDouble(),
      pressure: ((current['pressure_mb'] ?? 1013) as num).toInt(),
      uvIndex: ((current['uv'] ?? 0) as num).toInt(),
      location: '${location['name'] ?? 'Unknown'}, ${location['country'] ?? ''}',
      timestamp: DateTime.now(),
      icon: condition['icon'] ?? '',
    );
  }

  // Keep old OpenWeatherMap parser for backward compatibility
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
  // 🔑 YOUR WEATHERAPI.COM API KEY ✅
  static const String apiKey = '51cd91acb4ce4215953112301262707';
  static const String baseUrl = 'https://api.weatherapi.com/v1';
  static const Duration timeout = Duration(seconds: 10);

  // Legacy OpenWeatherMap URLs (kept for backward compatibility)
  static const String geoUrl = 'https://api.openweathermap.org/geo/1.0';

  // -----------------------------
  // Get current location (REQUIRED BY weather_screen.dart)
  // -----------------------------
  Future<Position> getCurrentLocation() async {
    print('📍 Getting current location...');

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable GPS.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied');
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );

    print('✅ Location obtained: ${position.latitude}, ${position.longitude}');
    return position;
  }

  // -----------------------------
  // Get coordinates from city name (REQUIRED BY weather_screen.dart)
  // -----------------------------
  Future<Map<String, dynamic>> getCoordinatesFromCity(String cityName) async {
    print('🔍 Searching for city: $cityName');

    final url = Uri.parse('$baseUrl/search.json?key=$apiKey&q=$cityName');

    try {
      final response = await http.get(url).timeout(timeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isEmpty) {
          throw Exception('City not found. Please check the spelling.');
        }

        print('✅ City found: ${data[0]['name']}, ${data[0]['country']}');

        return {
          'lat': data[0]['lat'],
          'lon': data[0]['lon'],
        };
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API key. Please check your WeatherAPI.com key.');
      } else {
        throw Exception('Failed to find city');
      }
    } on SocketException {
      throw Exception('No Internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      throw Exception('Error finding city: $e');
    }
  }

  // -----------------------------
  // Get location details - IMPROVED VERSION ✅
  // -----------------------------
  Future<Map<String, String>> getLocationDetails(double lat, double lon) async {
    print('🌍 Getting location details...');

    try {
      // Use WeatherAPI.com for location details
      final url = Uri.parse('$baseUrl/current.json?key=$apiKey&q=$lat,$lon');
      final response = await http.get(url).timeout(timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final location = data['location'];
        final city = location['name'];
        final country = location['country'];

        print('✅ Location: $city, $country');

        return {
          'city': city,
          'country': country,
        };
      }
    } catch (e) {
      print('❌ API location error: $e');
    }

    // Fallback: Try reverse geocoding
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lon);
      if (placemarks.isNotEmpty) {
        final placemark = placemarks[0];
        final city = placemark.locality ??
            placemark.subAdministrativeArea ??
            placemark.administrativeArea ??
            'Unknown Location';
        final country = placemark.country ?? '';

        return {
          'city': city,
          'country': country,
        };
      }
    } catch (e) {
      print('❌ Geocoding error: $e');
    }

    // Final fallback
    return {
      'city': 'Lat: ${lat.toStringAsFixed(2)}, Lon: ${lon.toStringAsFixed(2)}',
      'country': ''
    };
  }

  // -----------------------------
  // Get current weather (REQUIRED BY weather_screen.dart) - UPDATED ✅
  // -----------------------------
  Future<Map<String, dynamic>> getCurrentWeather(double lat, double lon) async {
    print('🌤️ Fetching current weather...');

    final url = Uri.parse('$baseUrl/current.json?key=$apiKey&q=$lat,$lon&aqi=yes');

    try {
      print('📡 API URL: $url');

      final response = await http.get(url).timeout(timeout);

      print('📊 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Weather data received successfully!');

        // Convert WeatherAPI.com format to match your existing code structure
        return {
          'main': {
            'temp': data['current']['temp_c'] ?? 0,
            'feels_like': data['current']['feelslike_c'] ?? 0,
            'humidity': data['current']['humidity'] ?? 0,
            'pressure': data['current']['pressure_mb'] ?? 1013,
          },
          'weather': [
            {
              'main': data['current']['condition']['text'] ?? 'Unknown',
              'description': data['current']['condition']['text'] ?? 'Unknown',
              'icon': data['current']['condition']['icon'] ?? '',
            }
          ],
          'wind': {
            'speed': data['current']['wind_kph'] ?? 0,
          },
          'name': data['location']['name'] ?? 'Unknown',
          'dt': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        };
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API key. Please check your WeatherAPI.com key.');
      } else {
        throw Exception('Failed to load weather data');
      }
    } on SocketException {
      throw Exception('No Internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      print('❌ ERROR: $e');
      throw Exception('Error fetching weather: $e');
    }
  }

  // -----------------------------
  // Get hourly forecast (REQUIRED BY weather_screen.dart) - FIXED WITH NULL SAFETY ✅
  // -----------------------------
  Future<Map<String, dynamic>> getHourlyForecast(double lat, double lon) async {
    print('📅 Fetching hourly forecast...');

    final url = Uri.parse('$baseUrl/forecast.json?key=$apiKey&q=$lat,$lon&days=3&aqi=no');

    try {
      final response = await http.get(url).timeout(timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Forecast data received!');

        // Convert WeatherAPI.com format to match your existing code structure
        List<Map<String, dynamic>> hourlyList = [];

        final forecastDays = data['forecast']?['forecastday'] ?? [];

        for (var day in forecastDays) {
          final hours = day['hour'] ?? [];

          for (var hour in hours) {
            // Parse timestamp safely - USE time_epoch FIELD ✅
            int timestamp;
            try {
              if (hour['time_epoch'] != null) {
                // WeatherAPI provides Unix timestamp directly
                timestamp = hour['time_epoch'];
              } else if (hour['time'] != null) {
                // Fallback: parse ISO string
                timestamp = DateTime.parse(hour['time']).millisecondsSinceEpoch ~/ 1000;
              } else {
                // Last resort: use current time
                timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
              }
            } catch (e) {
              print('⚠️ Timestamp parse error: $e, using current time');
              timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
            }

            // Safe null checking for all fields
            final condition = hour['condition'] ?? {};

            hourlyList.add({
              'dt': timestamp,
              'main': {
                'temp': (hour['temp_c'] ?? 0).toDouble(),
                'feels_like': (hour['feelslike_c'] ?? 0).toDouble(),
                'humidity': hour['humidity'] ?? 0,
                'pressure': (hour['pressure_mb'] ?? 1013).toDouble(),
              },
              'weather': [
                {
                  'main': condition['text'] ?? 'Unknown',
                  'description': condition['text'] ?? 'Unknown',
                  'icon': condition['icon'] ?? '',
                }
              ],
              'wind': {
                'speed': (hour['wind_kph'] ?? 0).toDouble(),
              },
            });
          }
        }

        print('✅ Parsed ${hourlyList.length} hourly forecasts');

        return {
          'list': hourlyList,
          'city': {
            'name': data['location']?['name'] ?? 'Unknown',
          }
        };
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API key. Please check your WeatherAPI.com key.');
      } else {
        throw Exception('Failed to load forecast data');
      }
    } on SocketException {
      throw Exception('No Internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      print('❌ ERROR: $e');
      throw Exception('Error fetching forecast: $e');
    }
  }

  // -----------------------------
  // Get weather by coordinates - UPDATED ✅
  // -----------------------------
  Future<Map<String, dynamic>> getWeatherByCoordinates(double lat, double lon) async {
    return await getCurrentWeather(lat, lon);
  }

  // -----------------------------
  // Get weather icon (REQUIRED BY weather_screen.dart)
  // -----------------------------
  String getWeatherIcon(String condition) {
    final conditionLower = condition.toLowerCase();
    if (conditionLower.contains('clear') || conditionLower.contains('sunny')) return '☀️';
    if (conditionLower.contains('cloud') || conditionLower.contains('overcast')) return '☁️';
    if (conditionLower.contains('rain') || conditionLower.contains('drizzle')) return '🌧️';
    if (conditionLower.contains('thunder')) return '⛈️';
    if (conditionLower.contains('snow')) return '❄️';
    if (conditionLower.contains('mist') || conditionLower.contains('fog')) return '🌫️';
    return '🌤️';
  }

  // -----------------------------
  // Get farming advice (REQUIRED BY weather_screen.dart)
  // -----------------------------
  String getFarmingAdvice(double temp, int humidity, String condition) {
    final conditionLower = condition.toLowerCase();

    if (conditionLower.contains('rain')) {
      return 'Rainy conditions detected. Avoid irrigation and field work.';
    } else if (temp > 35) {
      return 'High temperature alert. Ensure adequate irrigation for crops.';
    } else if (temp < 10) {
      return 'Cold weather. Protect sensitive crops from frost damage.';
    } else if (humidity > 80) {
      return 'High humidity. Monitor crops for fungal diseases.';
    } else if (temp >= 20 && temp <= 30 && humidity >= 40 && humidity <= 70) {
      return 'Good conditions for watering crops. Morning irrigation recommended.';
    } else {
      return 'Moderate temperature ideal for crop growth. Monitor for pests.';
    }
  }

  // -----------------------------
  // LEGACY METHODS (Keep for backward compatibility)
  // -----------------------------
  static Future<WeatherData?> getWeatherByCity(String city) async {
    final url = Uri.parse('$baseUrl/current.json?key=$apiKey&q=$city&aqi=yes');
    try {
      final response = await http.get(url).timeout(timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return WeatherData.fromWeatherApiJson(data);
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API key. Please check your WeatherAPI.com key.');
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

  static Future<List<WeatherData>> getForecast(double lat, double lon, int days) async {
    final url = Uri.parse('$baseUrl/forecast.json?key=$apiKey&q=$lat,$lon&days=$days&aqi=no');
    try {
      final response = await http.get(url).timeout(timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final locationName = data['location']['name'] ?? 'Unknown Location';
        final List<dynamic> forecastDays = data['forecast']['forecastday'] ?? [];

        final forecasts = forecastDays.map((day) {
          final dayData = day['day'] ?? {};
          final condition = dayData['condition'] ?? {};

          return WeatherData(
            temperature: ((dayData['avgtemp_c'] ?? 0) as num).toDouble(),
            feelsLike: ((dayData['avgtemp_c'] ?? 0) as num).toDouble(),
            condition: condition['text'] ?? 'Unknown',
            description: condition['text'] ?? 'Unknown',
            humidity: dayData['avghumidity'] ?? 0,
            windSpeed: ((dayData['maxwind_kph'] ?? 0) as num).toDouble(),
            pressure: 1013, // WeatherAPI doesn't provide daily pressure
            uvIndex: ((dayData['uv'] ?? 0) as num).toInt(),
            location: locationName,
            timestamp: DateTime.parse(day['date'] ?? DateTime.now().toString()),
            icon: condition['icon'] ?? '',
          );
        }).toList();
        return forecasts;
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API key. Please check your WeatherAPI.com key.');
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

  static Future<WeatherData?> getWeatherForCurrentLocation() async {
    try {
      final weatherService = WeatherService();
      final position = await weatherService.getCurrentLocation();

      final url = Uri.parse('$baseUrl/current.json?key=$apiKey&q=${position.latitude},${position.longitude}&aqi=yes');
      final response = await http.get(url).timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return WeatherData.fromWeatherApiJson(data);
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API key. Please check your WeatherAPI.com key.');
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
      case 'sunny':
        return 'Clear Sky';
      case 'clouds':
      case 'cloudy':
      case 'overcast':
        return 'Cloudy';
      case 'rain':
      case 'rainy':
        return 'Rainy';
      case 'drizzle':
        return 'Drizzle';
      case 'thunderstorm':
      case 'thunder':
        return 'Thunderstorm';
      case 'snow':
      case 'snowy':
        return 'Snowy';
      case 'mist':
      case 'fog':
      case 'foggy':
        return 'Foggy';
      default:
        return condition;
    }
  }

  static WeatherData getMockWeatherData() {
    return WeatherData(
      temperature: 28.5,
      feelsLike: 30.0,
      condition: 'Sunny',
      description: 'Clear sky',
      icon: '01d',
      humidity: 65,
      windSpeed: 12.5,
      pressure: 1013,
      uvIndex: 7,
      location: 'Mock City',
      timestamp: DateTime.now(),
    );
  }
}