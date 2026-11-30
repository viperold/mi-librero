import 'package:flutter/material.dart';

class AppTheme {
  // Paleta principal.
  static const Color walnut = Color(0xFF4A3022);
  static const Color wood = Color(0xFF966747);
  static const Color cream = Color(0xFFF4EBDD);
  static const Color forest = Color(0xFF385C4B);
  static const Color gold = Color(0xFFC5A46D);

  // Paleta oscura.
  static const Color darkBackground = Color(0xFF191613);
  static const Color darkSurface = Color(0xFF27221E);
  static const Color darkWalnut = Color(0xFF30251F);
  static const Color lightForest = Color(0xFFA9C8B4);

  // Modo claro.
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: forest,
        brightness: Brightness.light,
      ).copyWith(primary: forest, onPrimary: Colors.white, onSurface: walnut),
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: walnut,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: forest,
        foregroundColor: Colors.white,
      ),
    );
  }

  // Modo oscuro.
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: lightForest,
            brightness: Brightness.dark,
          ).copyWith(
            primary: lightForest,
            onPrimary: darkBackground,
            surface: darkSurface,
            onSurface: cream,
          ),
      scaffoldBackgroundColor: darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkWalnut,
        foregroundColor: cream,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: darkSurface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: lightForest,
        foregroundColor: darkBackground,
      ),
    );
  }
}
