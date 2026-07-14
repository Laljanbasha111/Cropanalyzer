import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ThemeProvider manages theme mode, colors, fonts, and persistence
/// for the Crop Analyzer app.
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  Color _primaryColor = Colors.green;
  Color _accentColor = Colors.greenAccent;
  double _fontSize = 16.0;
  String _fontFamily = 'Roboto';

  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isLightMode => _themeMode == ThemeMode.light;
  bool get isSystemMode => _themeMode == ThemeMode.system;
  ThemeMode get themeMode => _themeMode;
  Color get primaryColor => _primaryColor;
  Color get accentColor => _accentColor;
  double get fontSize => _fontSize;
  String get fontFamily => _fontFamily;

  ThemeData get currentTheme =>
      _themeMode == ThemeMode.dark ? _buildDarkTheme(_primaryColor) : _buildLightTheme(_primaryColor);

  /// Initialize theme from saved preferences.
  Future<void> initialize() async {
    await loadTheme();
  }

  /// Set theme mode (light/dark/system).
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await saveTheme();
    _notifyListeners();
  }

  /// Toggle between light and dark mode.
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setLightTheme();
    } else {
      await setDarkTheme();
    }
  }

  /// Set light theme.
  Future<void> setLightTheme() async {
    _themeMode = ThemeMode.light;
    await saveTheme();
    _notifyListeners();
  }

  /// Set dark theme.
  Future<void> setDarkTheme() async {
    _themeMode = ThemeMode.dark;
    await saveTheme();
    _notifyListeners();
  }

  /// Set system theme.
  Future<void> setSystemTheme() async {
    _themeMode = ThemeMode.system;
    await saveTheme();
    _notifyListeners();
  }

  /// Set primary color.
  Future<void> setPrimaryColor(Color color) async {
    _primaryColor = color;
    await saveTheme();
    _notifyListeners();
  }

  /// Set accent color.
  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    await saveTheme();
    _notifyListeners();
  }

  /// Set font size.
  Future<void> setFontSize(double size) async {
    _fontSize = size.clamp(12.0, 24.0);
    await saveTheme();
    _notifyListeners();
  }

  /// Set font family.
  Future<void> setFontFamily(String family) async {
    _fontFamily = family;
    await saveTheme();
    _notifyListeners();
  }

  /// Apply predefined custom theme.
  Future<void> applyCustomTheme(String themeName) async {
    switch (themeName.toLowerCase()) {
      case 'green':
        _primaryColor = Colors.green;
        _accentColor = Colors.greenAccent;
        break;
      case 'blue':
        _primaryColor = Colors.blue;
        _accentColor = Colors.lightBlueAccent;
        break;
      case 'orange':
        _primaryColor = Colors.orange;
        _accentColor = Colors.deepOrangeAccent;
        break;
      case 'purple':
        _primaryColor = Colors.purple;
        _accentColor = Colors.deepPurpleAccent;
        break;
      case 'red':
        _primaryColor = Colors.red;
        _accentColor = Colors.redAccent;
        break;
      default:
        _primaryColor = Colors.green;
        _accentColor = Colors.greenAccent;
    }
    await saveTheme();
    _notifyListeners();
  }

  /// Reset theme to default.
  Future<void> resetTheme() async {
    _themeMode = ThemeMode.system;
    _primaryColor = Colors.green;
    _accentColor = Colors.greenAccent;
    _fontSize = 16.0;
    _fontFamily = 'Roboto';
    await saveTheme();
    _notifyListeners();
  }

  /// Save theme settings to SharedPreferences.
  Future<void> saveTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('themeMode', _themeMode.toString());
      await prefs.setString('primaryColor', _getHexFromColor(_primaryColor));
      await prefs.setString('accentColor', _getHexFromColor(_accentColor));
      await prefs.setDouble('fontSize', _fontSize);
      await prefs.setString('fontFamily', _fontFamily);
    } catch (e) {
      log('Error saving theme: $e');
    }
  }

  /// Load theme settings from SharedPreferences.
  Future<void> loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeString = prefs.getString('themeMode');
      if (modeString != null) {
        if (modeString.contains('dark')) {
          _themeMode = ThemeMode.dark;
        } else if (modeString.contains('light')) {
          _themeMode = ThemeMode.light;
        } else {
          _themeMode = ThemeMode.system;
        }
      }
      final primaryHex = prefs.getString('primaryColor');
      final accentHex = prefs.getString('accentColor');
      if (primaryHex != null) _primaryColor = _getColorFromHex(primaryHex);
      if (accentHex != null) _accentColor = _getColorFromHex(accentHex);
      _fontSize = prefs.getDouble('fontSize') ?? 16.0;
      _fontFamily = prefs.getString('fontFamily') ?? 'Roboto';
      _notifyListeners();
    } catch (e) {
      log('Error loading theme: $e');
    }
  }

  /// Build light theme.
  ThemeData _buildLightTheme(Color primary) {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: primary,
      colorScheme: ColorScheme.fromSeed(seedColor: primary, brightness: Brightness.light),
      scaffoldBackgroundColor: Colors.white,
      cardColor: Colors.white,
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: Colors.grey,
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(fontSize: _fontSize, fontFamily: _fontFamily, color: Colors.black),
        bodyMedium: TextStyle(fontSize: _fontSize - 2, fontFamily: _fontFamily, color: Colors.black87),
      ),
      iconTheme: IconThemeData(color: primary),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  /// Build dark theme.
  ThemeData _buildDarkTheme(Color primary) {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: primary,
      colorScheme: ColorScheme.fromSeed(seedColor: primary, brightness: Brightness.dark),
      scaffoldBackgroundColor: Colors.black,
      cardColor: Colors.grey[900],
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.grey[900],
        selectedItemColor: primary,
        unselectedItemColor: Colors.grey,
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(fontSize: _fontSize, fontFamily: _fontFamily, color: Colors.white),
        bodyMedium: TextStyle(fontSize: _fontSize - 2, fontFamily: _fontFamily, color: Colors.white70),
      ),
      iconTheme: IconThemeData(color: primary),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  /// Convert hex string to Color.
  Color _getColorFromHex(String hex) {
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  /// Convert Color to hex string.
  String _getHexFromColor(Color color) {
    return '#${color.value.toRadixString(16).substring(2)}';
  }

  /// Notify listeners safely.
  void _notifyListeners() {
    notifyListeners();
  }
}