// lib/config/app_theme.dart

import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF1A3A6B);
  static const primary2 = Color(0xFF0F2550);
  static const accent = Color(0xFFF97316);
  static const bg = Color(0xFFF0F4F8);
  static const bg2 = Color(0xFFFFFFFF);
  static const text = Color(0xFF1A1A2E);
  static const text2 = Color(0xFF4A5568);
  static const text3 = Color(0xFF718096);
  static const green = Color(0xFF047857);
  static const greenBg = Color(0xFFECFDF5);
  static const greenBorder = Color(0xFF10B981);
  static const red = Color(0xFFB91C1C);
  static const redBg = Color(0xFFFEF2F2);
  static const border = Color(0xFFE2E8F0);
  static const gold = Color(0xFFD4AF37);
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.bg2,
        background: AppColors.bg,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bg2,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: EdgeInsets.zero,
      ),
      fontFamily: 'NotoSans',
    );
  }
}