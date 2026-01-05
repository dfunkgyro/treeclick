// File: app_themes.dart
import 'package:flutter/material.dart';

class AppThemes {
  // Futuristic Dark Theme (Primary)
  static final ThemeData futuristicDark = ThemeData.dark().copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blueAccent,
      brightness: Brightness.dark,
      primary: Colors.blueAccent,
      secondary: Colors.cyanAccent,
    ),
    scaffoldBackgroundColor: const Color(0xFF0A0A0A),
    cardColor: const Color(0xFF1A1A1A),
    textTheme: TextTheme(
      displayLarge: const TextStyle(
          fontFamily: 'Roboto', fontSize: 32, fontWeight: FontWeight.bold),
      displayMedium: const TextStyle(
          fontFamily: 'Roboto', fontSize: 24, fontWeight: FontWeight.bold),
      bodyLarge: TextStyle(
          fontFamily: 'Roboto', fontSize: 18, color: Colors.grey[300]),
      bodyMedium: TextStyle(
          fontFamily: 'Roboto', fontSize: 16, color: Colors.grey[400]),
    ),
    buttonTheme: ButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blueAccent),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.cyanAccent),
      ),
    ), dialogTheme: DialogThemeData(backgroundColor: const Color(0xFF1A1A1A)),
  );

  // Professional Blue Theme
  static final ThemeData professionalBlue = ThemeData.light().copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: Colors.blueGrey[50],
    cardColor: Colors.white,
    textTheme: TextTheme(
      displayLarge: TextStyle(
          fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue[900]),
      bodyLarge: TextStyle(fontSize: 18, color: Colors.blueGrey[800]),
    ),
  );

  // High Contrast Theme
  static final ThemeData highContrast = ThemeData.dark().copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.amber,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: Colors.black,
    cardColor: const Color(0xFF222222),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
          fontSize: 32, fontWeight: FontWeight.bold, color: Colors.amber),
      bodyLarge: TextStyle(fontSize: 18, color: Colors.white),
    ),
  );

  static List<ThemeData> get allThemes =>
      [futuristicDark, professionalBlue, highContrast];
  static List<String> get themeNames =>
      ['Futuristic Dark', 'Professional Blue', 'High Contrast'];
}
