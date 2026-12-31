import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Light palette (Warm cream, Olive-Sage, Terracotta & Blush)
  static const ivory = Color(0xFFFBF8F3);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceAltLight = Color(0xFFF4EFE6);
  static const borderLight = Color(0xFFE7DFD3);
  static const peach = Color(0xFFF4DBD0);
  static const terracotta = Color(0xFFD47D61);
  static const sage = Color(0xFF5E6B52);
  static const sageSoft = Color(0xFFE5EAE0);
  static const butter = Color(0xFFF4E6C1);
  static const ink = Color(0xFF23251F);
  static const mutedInk = Color(0xFF6B6E64);

  // Dark palette (Starry Charcoal-Slate, Sage-Teal & Soft Peach)
  static const charcoal = Color(0xFF0F1418);
  static const surfaceDark = Color(0xFF1C262E);
  static const surfaceAltDark = Color(0xFF141C22);
  static const borderDark = Color(0xFF2A3742);
  static const peachDark = Color(0xFFF2CEC0);
  static const sageDark = Color(0xFF86B4A6);
  static const inkDark = Color(0xFFF4F1EC);
  static const mutedInkDark = Color(0xFF9BA7B0);
}

class AppTheme {
  static ThemeData light() {
    final baseText = GoogleFonts.manropeTextTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.ivory,
      colorScheme: const ColorScheme.light(
        surface: AppColors.surfaceLight,
        primary: AppColors.sage,
        secondary: AppColors.terracotta,
        tertiary: AppColors.peach,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.ink,
      ),
      textTheme: baseText.copyWith(
        displaySmall: GoogleFonts.fraunces(color: AppColors.ink, fontWeight: FontWeight.w600),
        headlineMedium: GoogleFonts.fraunces(color: AppColors.ink, fontWeight: FontWeight.w600),
        headlineSmall: GoogleFonts.fraunces(color: AppColors.ink, fontWeight: FontWeight.w500),
        titleLarge: GoogleFonts.fraunces(color: AppColors.ink, fontWeight: FontWeight.w500),
        titleMedium: GoogleFonts.manrope(color: AppColors.ink, fontWeight: FontWeight.w600),
        bodyMedium: GoogleFonts.manrope(color: AppColors.ink),
        bodySmall: GoogleFonts.manrope(color: AppColors.mutedInk),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.fraunces(
          color: AppColors.ink,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.sage, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.sage,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 22),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.sage,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceLight,
        indicatorColor: AppColors.sageSoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.sage : AppColors.mutedInk,
          );
        }),
      ),
    );
  }

  static ThemeData dark() {
    final baseText = GoogleFonts.manropeTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.charcoal,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.surfaceDark,
        primary: AppColors.peachDark,
        secondary: AppColors.sageDark,
        onPrimary: AppColors.charcoal,
        onSecondary: AppColors.charcoal,
        onSurface: AppColors.inkDark,
      ),
      textTheme: baseText.copyWith(
        displaySmall: GoogleFonts.fraunces(color: AppColors.inkDark, fontWeight: FontWeight.w600),
        headlineMedium: GoogleFonts.fraunces(color: AppColors.inkDark, fontWeight: FontWeight.w600),
        headlineSmall: GoogleFonts.fraunces(color: AppColors.inkDark, fontWeight: FontWeight.w500),
        titleLarge: GoogleFonts.fraunces(color: AppColors.inkDark, fontWeight: FontWeight.w500),
        titleMedium: GoogleFonts.manrope(color: AppColors.inkDark, fontWeight: FontWeight.w600),
        bodyMedium: GoogleFonts.manrope(color: AppColors.inkDark),
        bodySmall: GoogleFonts.manrope(color: AppColors.mutedInkDark),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.inkDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.fraunces(
          color: AppColors.inkDark,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.borderDark, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.peachDark, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.peachDark,
          foregroundColor: AppColors.charcoal,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 22),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.peachDark,
        foregroundColor: AppColors.charcoal,
        elevation: 2,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceAltDark,
        indicatorColor: AppColors.surfaceDark,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.peachDark : AppColors.mutedInkDark,
          );
        }),
      ),
    );
  }
}
