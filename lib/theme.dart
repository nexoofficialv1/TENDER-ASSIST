import 'package:flutter/material.dart';

class TenderColors {
  static const navy = Color(0xFF073274);
  static const blue = Color(0xFF0D5BD7);
  static const teal = Color(0xFF12B8B0);
  static const orange = Color(0xFFFF941A);
  static const ink = Color(0xFF10233F);
  static const muted = Color(0xFF66758B);
  static const line = Color(0xFFE8EDF4);
  static const canvas = Color(0xFFF7F9FC);
}

class TenderTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: TenderColors.blue,
      brightness: Brightness.light,
      primary: TenderColors.blue,
      secondary: TenderColors.teal,
      surface: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: TenderColors.canvas,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: TenderColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: TenderColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: TenderColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: TenderColors.line),
        ),
      ),
    );
  }
}
