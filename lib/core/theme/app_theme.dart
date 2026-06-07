import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFFFFB74D), // Light Orange
        onPrimary: Colors.black, // Text on primary
        secondary: Color(0xFFE53935), // Red
        onSecondary: Colors.white, // Text on red
        error: Color(0xFFD32F2F),
        onError: Colors.white,
        surface: Colors.white, // White Background
        onSurface: Colors.black, // Black text on white
        tertiary: Color(0xFFFFEB3B), // Yellow accents
        onTertiary: Colors.black,
      ),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white, // Clean white app bar
        foregroundColor: Colors.black, // Black icons and text
        elevation: 0,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFB74D), // Light Orange button
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFFE53935), // Red text
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
