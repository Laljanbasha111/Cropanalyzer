import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Centralized text style definitions for the Crop Analyzer app.
/// Provides consistent typography hierarchy, color usage, and theme-aware text styles.
class AppTextStyle {
  //=============================
  // Font Family
  //=============================
  static const String _fontFamily = 'Roboto';

  //=============================
  // Font Weights
  //=============================
  static const FontWeight light = FontWeight.w300;
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  //=============================
  // Headings
  //=============================
  static const TextStyle h1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 32,
    fontWeight: bold,
    color: AppColors.textPrimary,
    letterSpacing: 0.5,
    height: 1.3,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: bold,
    color: AppColors.textPrimary,
    letterSpacing: 0.25,
    height: 1.3,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: semiBold,
    color: AppColors.textPrimary,
    letterSpacing: 0.15,
    height: 1.3,
  );

  static const TextStyle h4 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: semiBold,
    color: AppColors.textPrimary,
    letterSpacing: 0.1,
    height: 1.3,
  );

  static const TextStyle h5 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: medium,
    color: AppColors.textPrimary,
    letterSpacing: 0.1,
    height: 1.3,
  );

  static const TextStyle h6 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: medium,
    color: AppColors.textPrimary,
    letterSpacing: 0.1,
    height: 1.3,
  );

  //=============================
  // Body Text
  //=============================
  static const TextStyle body1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: regular,
    color: AppColors.textPrimary,
    height: 1.5,
  );

  static const TextStyle body2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: regular,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: regular,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  //=============================
  // Captions & Labels
  //=============================
  static const TextStyle caption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: regular,
    color: AppColors.textSecondary,
    letterSpacing: 0.2,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: medium,
    color: AppColors.textPrimary,
    letterSpacing: 0.1,
  );

  //=============================
  // Buttons
  //=============================
  static const TextStyle button = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: semiBold,
    color: Colors.white,
    letterSpacing: 0.5,
  );

  //=============================
  // Input Fields
  //=============================
  static const TextStyle input = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: regular,
    color: AppColors.textPrimary,
  );

  static const TextStyle hint = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: regular,
    color: AppColors.textSecondary,
  );

  //=============================
  // Specialized Text Styles
  //=============================
  static const TextStyle appBarTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: bold,
    color: Colors.white,
    letterSpacing: 0.2,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: semiBold,
    color: AppColors.textPrimary,
  );

  static const TextStyle sectionHeader = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: bold,
    color: AppColors.primary,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: medium,
    color: AppColors.textSecondary,
  );

  static const TextStyle placeholder = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: regular,
    color: AppColors.textDisabled,
  );

  static const TextStyle errorMessage = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: medium,
    color: AppColors.error,
  );

  static const TextStyle successMessage = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: medium,
    color: AppColors.success,
  );

  static const TextStyle warningMessage = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: medium,
    color: AppColors.warning,
  );

  //=============================
  // Theme-Aware Text Styles
  //=============================

  /// Helper method to get text color based on theme
  static Color _getTextColor(bool isDark) {
    return isDark ? Colors.white : AppColors.textPrimary;
  }

  static TextStyle getHeading(int level, {bool isDark = false}) {
    final color = _getTextColor(isDark);
    switch (level) {
      case 1:
        return h1.copyWith(color: color);
      case 2:
        return h2.copyWith(color: color);
      case 3:
        return h3.copyWith(color: color);
      case 4:
        return h4.copyWith(color: color);
      case 5:
        return h5.copyWith(color: color);
      case 6:
        return h6.copyWith(color: color);
      default:
        return h6.copyWith(color: color);
    }
  }

  static TextStyle getBodyText(bool isLarge, {bool isDark = false}) {
    final color = _getTextColor(isDark);
    return isLarge
        ? body1.copyWith(color: color)
        : body2.copyWith(color: isDark ? Colors.grey.shade400 : AppColors.textSecondary);
  }

  static TextStyle getColoredText(Color color, {double fontSize = 14}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: regular,
      color: color,
    );
  }

  static TextStyle getBoldText({Color? color, double fontSize = 16}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: bold,
      color: color ?? AppColors.textPrimary,
    );
  }

  //=============================
  // Utility Styles
  //=============================
  static TextStyle disabledText({bool isDark = false}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: 14,
      fontWeight: regular,
      color: isDark ? Colors.grey.shade600 : AppColors.textDisabled,
    );
  }

  static TextStyle linkText({Color color = AppColors.primary}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: 14,
      fontWeight: medium,
      color: color,
      decoration: TextDecoration.underline,
    );
  }

  static TextStyle smallHint({bool isDark = false}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: 12,
      fontWeight: regular,
      color: isDark ? Colors.grey.shade400 : AppColors.textSecondary,
    );
  }

  static TextStyle timestamp({bool isDark = false}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: 12,
      fontWeight: regular,
      color: isDark ? Colors.grey.shade500 : AppColors.textSecondary,
    );
  }
}