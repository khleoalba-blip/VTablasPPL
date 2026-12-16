import 'package:flutter/material.dart';

const Color kAzulMarca = Color(0xFF0E63C4);
const Color kAzulOscuro = Color(0xFF0B3F7A);
const Color kFondo = Color(0xFFF4F6FA);

ThemeData construirTema() {
  final esquema = ColorScheme.fromSeed(
    seedColor: kAzulMarca,
    brightness: Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: kFondo,
    appBarTheme: const AppBarTheme(
      backgroundColor: kAzulOscuro,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
  );
}
