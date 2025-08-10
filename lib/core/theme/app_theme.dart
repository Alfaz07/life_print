import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    primaryColor: const Color(0xFF6C3EFF),
    scaffoldBackgroundColor: const Color(0xFFF6F4FF),
    cardColor: const Color(0xFFE8E3FF),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      backgroundColor: Color(0xFFF6F4FF),
      foregroundColor: Color(0xFF222B45),
      centerTitle: true,
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF6C3EFF),
      primary: const Color(0xFF6C3EFF),
      secondary: const Color(0xFFB6A7FF),
      background: const Color(0xFFF6F4FF),
      surface: const Color(0xFFE8E3FF),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 24,
        color: Color(0xFF222B45),
      ),
      titleMedium: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 18,
        color: Color(0xFF222B45),
      ),
      bodyLarge: TextStyle(fontSize: 16, color: Color(0xFF4B587C)),
      bodyMedium: TextStyle(fontSize: 14, color: Color(0xFF4B587C)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Color(0xFFE8E3FF),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF6C3EFF),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF6C3EFF),
        side: const BorderSide(color: Color(0xFF6C3EFF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      ),
    ),
  );

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    primaryColor: const Color(0xFF6C3EFF),
    scaffoldBackgroundColor: const Color(0xFF23203A),
    cardColor: const Color(0xFF2A2540),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      backgroundColor: Color(0xFF23203A),
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF6C3EFF),
      brightness: Brightness.dark,
      primary: const Color(0xFF6C3EFF),
      secondary: const Color(0xFFB6A7FF),
      background: const Color(0xFF23203A),
      surface: const Color(0xFF2A2540),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 24,
        color: Colors.white,
      ),
      titleMedium: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 18,
        color: Colors.white,
      ),
      bodyLarge: TextStyle(fontSize: 16, color: Color(0xFFB6A7FF)),
      bodyMedium: TextStyle(fontSize: 14, color: Color(0xFFB6A7FF)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Color(0xFF2A2540),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF6C3EFF),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF6C3EFF),
        side: const BorderSide(color: Color(0xFF6C3EFF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      ),
    ),
  );
}
