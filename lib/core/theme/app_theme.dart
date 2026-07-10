import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tema de la app basado en el branding de YosbalTech.
///
/// Tipografía: el branding usa la fuente "Technovier", que no está disponible
/// públicamente. Mientras se obtienen los archivos .ttf/.otf se usa como
/// fallback Orbitron (títulos, estilo tech) y Exo 2 (cuerpo) de Google Fonts.
/// Cuando se tenga Technovier: agregar los archivos en assets/fonts, declarar
/// la familia en pubspec.yaml y reemplazar las referencias de este archivo.
abstract final class AppTheme {
  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppColors.primary,
      secondary: AppColors.cyan,
      surface: AppColors.darkSurface,
      onPrimary: AppColors.white,
      onSurface: AppColors.lightGray,
    );

    return _base(colorScheme).copyWith(
      scaffoldBackgroundColor: AppColors.darkBackground,
    );
  }

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      secondary: AppColors.cyan,
    );

    return _base(colorScheme);
  }

  static ThemeData _base(ColorScheme colorScheme) {
    final baseTextTheme = ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
    ).textTheme;

    final textTheme = GoogleFonts.exo2TextTheme(baseTextTheme).copyWith(
      displayLarge: GoogleFonts.orbitron(textStyle: baseTextTheme.displayLarge),
      displayMedium:
          GoogleFonts.orbitron(textStyle: baseTextTheme.displayMedium),
      displaySmall: GoogleFonts.orbitron(textStyle: baseTextTheme.displaySmall),
      headlineLarge:
          GoogleFonts.orbitron(textStyle: baseTextTheme.headlineLarge),
      headlineMedium:
          GoogleFonts.orbitron(textStyle: baseTextTheme.headlineMedium),
      headlineSmall:
          GoogleFonts.orbitron(textStyle: baseTextTheme.headlineSmall),
      titleLarge: GoogleFonts.orbitron(textStyle: baseTextTheme.titleLarge),
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      // Campos tipo píldora con relleno translúcido y borde claro, según la
      // referencia de diseño del login. El label vive dentro del campo
      // (no flota) para conservar la silueta de píldora.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white.withValues(alpha: 0.06),
        floatingLabelBehavior: FloatingLabelBehavior.never,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 16,
        ),
        prefixIconColor: AppColors.lightGray.withValues(alpha: 0.8),
        suffixIconColor: AppColors.lightGray.withValues(alpha: 0.8),
        labelStyle: TextStyle(
          color: AppColors.lightGray.withValues(alpha: 0.9),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(
            color: AppColors.lightGray.withValues(alpha: 0.45),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          // Botón tipo píldora, según la referencia de diseño del login.
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
