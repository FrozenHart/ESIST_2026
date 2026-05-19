import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Light Mode Colors ──
  static const Color lightBackground = Color(0xFFF9FAFB); // gray-50
  static const Color lightSurface = Colors.white;
  static const Color lightCardBorder = Color(0xFFE5E7EB); // gray-200
  static const Color lightPrimary = Color(0xFF2563EB); // blue-600
  static const Color lightPrimaryDark = Color(0xFF1D4ED8); // blue-700
  static const Color lightAccent = Color(0xFF3B82F6); // blue-500
  static const Color lightTextPrimary = Color(0xFF111827); // gray-900
  static const Color lightTextSecondary = Color(0xFF6B7280); // gray-500
  static const Color lightInputBg = Color(0xFFF3F4F6); // gray-100
  static const Color lightInputBgHover = Color(0xFFE5E7EB); // gray-200

  // ── Dark Mode Colors ──
  static const Color darkBackground = Color(0xFF09090B); // zinc-950
  static const Color darkSurface = Color(0xFF18181B); // zinc-900
  static const Color darkCardBorder = Color(0xFF27272A); // zinc-800
  static const Color darkPrimary = Color(0xFFFACC15); // yellow-400
  static const Color darkPrimaryDark = Color(0xFFEAB308); // yellow-500
  static const Color darkAccent = Color(0xFFFACC15); // yellow-400
  static const Color darkTextPrimary = Colors.white;
  static const Color darkTextSecondary = Color(0xFFA1A1AA); // zinc-400
  static const Color darkInputBg = Color(0xFF27272A); // zinc-800
  static const Color darkInputBgHover = Color(0xFF3F3F46); // zinc-700

  // ── Shared Colors ──
  static const Color green400 = Color(0xFF4ADE80);
  static const Color green500 = Color(0xFF22C55E);
  static const Color green600 = Color(0xFF16A34A);
  static const Color red500 = Color(0xFFEF4444);
  static const Color red600 = Color(0xFFDC2626);
  static const Color blue400 = Color(0xFF60A5FA);
  static const Color blue500 = Color(0xFF3B82F6);
  static const Color blue600 = Color(0xFF2563EB);
  static const Color orange500 = Color(0xFFF97316);

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: lightPrimary,
        onPrimary: Colors.white,
        surface: lightSurface,
        onSurface: lightTextPrimary,
        error: red600,
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightSurface,
        foregroundColor: lightTextPrimary,
        elevation: 0,
      ),
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: darkPrimary,
        onPrimary: Color(0xFF09090B),
        surface: darkSurface,
        onSurface: darkTextPrimary,
        error: red500,
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkTextPrimary,
        elevation: 0,
      ),
    );
  }
}
