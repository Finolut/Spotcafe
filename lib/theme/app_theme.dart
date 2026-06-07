// lib/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  static const Color accent      = Color(0xFFB16E39);
  static const Color accentLight = Color(0xFFF5ECE4);

  // Light
  static const Color bgLight     = Color(0xFFF7F7F7);
  static const Color surfaceL    = Color(0xFFFFFFFF);
  static const Color surfaceVarL = Color(0xFFF3F4F6);
  static const Color textPrimL   = Color(0xFF111111);
  static const Color textSecL    = Color(0xFF6B7280);
  static const Color borderL     = Color(0xFFE5E7EB);

  // Dark
  static const Color bgDark      = Color(0xFF0C0C0C);
  static const Color surfaceD    = Color(0xFF161616);
  static const Color surfaceVarD = Color(0xFF202020);
  static const Color textPrimD   = Color(0xFFF5F5F5);
  static const Color textSecD    = Color(0xFF9CA3AF);
  static const Color borderD     = Color(0xFF2A2A2A);

  // Semantic
  static const Color star        = Color(0xFFFFB800);
  static const Color success     = Color(0xFF22C55E);
  static const Color error       = Colors.redAccent;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgLight,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        onPrimary: Colors.white,
        secondary: AppColors.textSecL,
        surface: AppColors.surfaceL,
        onSurface: AppColors.textPrimL,
        outline: AppColors.borderL,
      ),
      textTheme: GoogleFonts.dmSansTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.textPrimL,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surfaceL,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderL, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceL,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textSecL,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 11),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgDark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        onPrimary: Colors.white,
        secondary: AppColors.textSecD,
        surface: AppColors.surfaceD,
        onSurface: AppColors.textPrimD,
        outline: AppColors.borderD,
      ),
      textTheme: GoogleFonts.dmSansTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.textPrimD,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surfaceD,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderD, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceD,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textSecD,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 11),
      ),
    );
  }
}
