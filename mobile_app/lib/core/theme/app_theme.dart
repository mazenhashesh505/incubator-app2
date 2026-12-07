import 'package:flutter/material.dart';

class LabColors {
  // Light Medical Palette
  static const Color lightBg = Color(0xFFF3F6FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFEAF0F7);
  static const Color lightBorder = Color(0xFFD6E0EC);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Dark Medical Palette
  static const Color darkBg = Color(0xFF080D16);
  static const Color darkSurface = Color(0xFF101928);
  static const Color darkSurfaceAlt = Color(0xFF172336);
  static const Color darkBorder = Color(0xFF22314A);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Semantic Medical Accents
  static const Color medicalCyan = Color(0xFF0EA5E9);
  static const Color medicalTeal = Color(0xFF0284C7);
  static const Color emeraldOk = Color(0xFF10B981);
  static const Color heatingAmber = Color(0xFFF97316);
  static const Color alertRed = Color(0xFFEF4444);
  static const Color humidityBlue = Color(0xFF3B82F6);
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: LabColors.medicalTeal,
        secondary: LabColors.emeraldOk,
        surface: LabColors.lightSurface,
        error: LabColors.alertRed,
        onPrimary: Colors.white,
        onSurface: LabColors.lightTextPrimary,
      ),
      scaffoldBackgroundColor: LabColors.lightBg,
      cardColor: LabColors.lightSurface,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: LabColors.lightSurface,
        foregroundColor: LabColors.lightTextPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LabColors.lightSurfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LabColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LabColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LabColors.medicalTeal, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: LabColors.medicalCyan,
        secondary: LabColors.emeraldOk,
        surface: LabColors.darkSurface,
        error: LabColors.alertRed,
        onPrimary: Color(0xFF04101C),
        onSurface: LabColors.darkTextPrimary,
      ),
      scaffoldBackgroundColor: LabColors.darkBg,
      cardColor: LabColors.darkSurface,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: LabColors.darkSurface,
        foregroundColor: LabColors.darkTextPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LabColors.darkSurfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LabColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LabColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LabColors.medicalCyan, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
