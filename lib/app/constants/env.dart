/// Environment configuration for Crop Analyzer app.
/// Supports multiple environments (dev, staging, prod).
class Env {
  static const String environment = String.fromEnvironment('ENV', defaultValue: 'dev');

  static bool get isDev => environment == 'dev';
  static bool get isStaging => environment == 'staging';
  static bool get isProd => environment == 'prod';

  static String get baseUrl {
    switch (environment) {
      case 'staging':
        return 'https://staging.api.cropanalyzer.com';
      case 'prod':
        return 'https://api.cropanalyzer.com';
      default:
        return 'https://dev.api.cropanalyzer.com';
    }
  }

  static String get firebaseProjectId {
    switch (environment) {
      case 'staging':
        return 'crop-analyzer-staging';
      case 'prod':
        return 'crop-analyzer-prod';
      default:
        return 'crop-analyzer-dev';
    }
  }

  static String get googleMapsApiKey => 'YOUR_GOOGLE_MAPS_API_KEY';
  static String get weatherApiKey => 'YOUR_WEATHER_API_KEY';
}