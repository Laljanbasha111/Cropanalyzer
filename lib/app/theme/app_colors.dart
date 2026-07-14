import 'package:flutter/material.dart';

/// Centralized color palette for the Crop Analyzer app.
/// Defines all color constants used throughout the app for consistency.
class AppColors {
  AppColors._();

  // -------------------- Brand Colors --------------------
  static const Color primary = Color(0xFF4CAF50); // Main green
  static const Color primaryDark = Color(0xFF388E3C);
  static const Color primaryLight = Color(0xFFC8E6C9);
  static const Color secondary = Color(0xFF8BC34A);
  static const Color secondaryDark = Color(0xFF689F38);
  static const Color secondaryLight = Color(0xFFDCEDC8);
  static const Color accent = Color(0xFF00C853); // Vibrant green accent

  // -------------------- Background Colors --------------------
  static const Color background = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFF9F9F9);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surface = Color(0xFFF5F5F5);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF2C2C2C);

  // -------------------- Text Colors --------------------
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textTertiary = Color(0xFF9E9E9E);
  static const Color textInverse = Color(0xFFFFFFFF);
  static const Color textDisabled = Color(0xFFBDBDBD);
  static const Color textHint = Color(0xFF9E9E9E);

  // -------------------- Status Colors --------------------
  static const Color success = Color(0xFF4CAF50);
  static const Color successLight = Color(0xFFC8E6C9);
  static const Color successDark = Color(0xFF2E7D32);

  static const Color error = Color(0xFFF44336);
  static const Color errorLight = Color(0xFFFFCDD2);
  static const Color errorDark = Color(0xFFD32F2F);

  static const Color warning = Color(0xFFFFC107);
  static const Color warningLight = Color(0xFFFFECB3);
  static const Color warningDark = Color(0xFFFFA000);

  static const Color info = Color(0xFF2196F3);
  static const Color infoLight = Color(0xFFBBDEFB);
  static const Color infoDark = Color(0xFF1976D2);

  // -------------------- Neutral Colors --------------------
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color grey50 = Color(0xFFFAFAFA);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);
  static const Color grey800 = Color(0xFF424242);
  static const Color grey900 = Color(0xFF212121);

  // -------------------- Border Colors --------------------
  static const Color border = Color(0xFFE0E0E0);
  static const Color borderLight = Color(0xFFF0F0F0);
  static const Color borderDark = Color(0xFF424242);
  static const Color borderFocus = Color(0xFF4CAF50);

  // -------------------- Shadow Colors --------------------
  static const Color shadowLight = Color(0x1A000000); // 10% opacity black
  static const Color shadowMedium = Color(0x33000000); // 20% opacity black
  static const Color shadowDark = Color(0x55000000); // 33% opacity black

  // -------------------- Overlay Colors --------------------
  static const Color overlayLight = Color(0x0D000000); // 5% opacity black
  static const Color overlayMedium = Color(0x1A000000); // 10% opacity black
  static const Color overlayDark = Color(0x33000000); // 20% opacity black
  static const Color overlayStrong = Color(0x66000000); // 40% opacity black

  // -------------------- Gradient Colors --------------------
  static const Gradient primaryGradient = LinearGradient(
    colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient secondaryGradient = LinearGradient(
    colors: [Color(0xFF8BC34A), Color(0xFFAED581)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient successGradient = LinearGradient(
    colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Gradient errorGradient = LinearGradient(
    colors: [Color(0xFFE53935), Color(0xFFEF5350)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Gradient warningGradient = LinearGradient(
    colors: [Color(0xFFFFA000), Color(0xFFFFD54F)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Gradient infoGradient = LinearGradient(
    colors: [Color(0xFF1976D2), Color(0xFF64B5F6)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Gradient backgroundGradient = LinearGradient(
    colors: [Color(0xFFE8F5E9), Color(0xFFFFFFFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // -------------------- UI Colors --------------------
  static const Color appBar = Color(0xFF4CAF50);
  static const Color bottomNav = Color(0xFFFFFFFF);
  static const Color icon = Color(0xFF4CAF50);
  static const Color iconInactive = Color(0xFF9E9E9E);
  static const Color divider = Color(0xFFE0E0E0);
  static const Color hint = Color(0xFF9E9E9E);
  static const Color inputFill = Color(0xFFF5F5F5);
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color inputFocus = Color(0xFF4CAF50);

  // -------------------- Chart Colors --------------------
  static const Color chartGreen = Color(0xFF66BB6A);
  static const Color chartYellow = Color(0xFFFFEB3B);
  static const Color chartRed = Color(0xFFE57373);
  static const Color chartBlue = Color(0xFF64B5F6);
  static const Color chartOrange = Color(0xFFFFB74D);
  static const Color chartPurple = Color(0xFFBA68C8);

  // -------------------- Transparency Variants --------------------
  static const Color primary10 = Color(0x1A4CAF50);
  static const Color primary20 = Color(0x334CAF50);
  static const Color primary40 = Color(0x664CAF50);
  static const Color primary60 = Color(0x994CAF50);
  static const Color primary80 = Color(0xCC4CAF50);

  static const Color black10 = Color(0x1A000000);
  static const Color black20 = Color(0x33000000);
  static const Color black40 = Color(0x66000000);
  static const Color black60 = Color(0x99000000);
  static const Color black80 = Color(0xCC000000);

  static const Color white10 = Color(0x1AFFFFFF);
  static const Color white20 = Color(0x33FFFFFF);
  static const Color white40 = Color(0x66FFFFFF);
  static const Color white60 = Color(0x99FFFFFF);
  static const Color white80 = Color(0xCCFFFFFF);

  // -------------------- MaterialColor Swatch --------------------
  static const MaterialColor primarySwatch = MaterialColor(
    0xFF4CAF50,
    <int, Color>{
      50: Color(0xFFE8F5E9),
      100: Color(0xFFC8E6C9),
      200: Color(0xFFA5D6A7),
      300: Color(0xFF81C784),
      400: Color(0xFF66BB6A),
      500: Color(0xFF4CAF50),
      600: Color(0xFF43A047),
      700: Color(0xFF388E3C),
      800: Color(0xFF2E7D32),
      900: Color(0xFF1B5E20),
    },
  );

  // -------------------- Color Scheme --------------------
  static const ColorScheme colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: primary,
    onPrimary: white,
    secondary: secondary,
    onSecondary: black,
    background: background,
    onBackground: textPrimary,
    surface: surface,
    onSurface: textPrimary,
    error: error,
    onError: white,
  );
}