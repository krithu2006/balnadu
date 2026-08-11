import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Core storybook palette
  static const saffron = Color(0xFFF4A259);
  static const saffronDeep = Color(0xFFE87F3C);
  static const maroon = Color(0xFF7A2E3D);
  static const maroonDeep = Color(0xFF5C1F2C);
  static const cream = Color(0xFFFFF8EE);
  static const creamCard = Color(0xFFFFFDF9);
  static const ink = Color(0xFF3B2A2F);

  // Brighter accents for interactive elements
  static const brightOrange = Color(0xFFFF8A3D);
  static const gold = Color(0xFFFFC53D);
  static const goldDeep = Color(0xFFE0A21A);
  static const softGreen = Color(0xFF5FBF6B);
  static const softGreenDeep = Color(0xFF2E7D3A);
  static const softGreenTint = Color(0xFFE1F5E3);
  static const clay = Color(0xFFC0564F);
  static const clayTint = Color(0xFFF9E0E0);

  // Paper tones for the reader page
  static const parchment = Color(0xFFFDF6E6);
  static const parchmentDeep = Color(0xFFF5E7C9);
}

/// Locale-aware font helpers. Baloo 2 / Nunito cover Latin + Devanagari but
/// have no Kannada glyphs, so Kannada swaps in the Baloo Tamma 2 + Noto Sans
/// Kannada pair — same rounded storybook feel, correct script.
class AppFonts {
  static bool isKannada(Locale? locale) => locale?.languageCode == 'kn';

  static TextStyle display(Locale? locale, {TextStyle? base}) =>
      isKannada(locale)
      ? GoogleFonts.balooTamma2(textStyle: base)
      : GoogleFonts.baloo2(textStyle: base);

  static TextStyle body(Locale? locale, {TextStyle? base}) => isKannada(locale)
      ? GoogleFonts.notoSansKannada(textStyle: base)
      : GoogleFonts.nunito(textStyle: base);

  /// Elegant italic serif for quotes. Lora carries no Devanagari or Kannada
  /// glyphs, so those locales fall back to the italicised body font.
  static TextStyle quote(Locale? locale, {TextStyle? base}) {
    final italic = (base ?? const TextStyle()).copyWith(
      fontStyle: FontStyle.italic,
    );
    return locale == null || locale.languageCode == 'en'
        ? GoogleFonts.lora(textStyle: italic)
        : body(locale, base: italic);
  }

  static TextTheme _displayTheme(Locale? locale) => isKannada(locale)
      ? GoogleFonts.balooTamma2TextTheme()
      : GoogleFonts.baloo2TextTheme();

  static TextTheme _bodyTheme(Locale? locale) => isKannada(locale)
      ? GoogleFonts.notoSansKannadaTextTheme()
      : GoogleFonts.nunitoTextTheme();
}

class AppTheme {
  /// Kept for callers that don't care about locale (tests, previews).
  static ThemeData get light => forLocale(const Locale('en', 'US'));

  static ThemeData forLocale(Locale? locale) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.saffron,
        brightness: Brightness.light,
        primary: AppColors.saffronDeep,
        secondary: AppColors.maroon,
        surface: AppColors.creamCard,
      ),
      scaffoldBackgroundColor: AppColors.cream,
    );

    final headlineFont = AppFonts._displayTheme(locale);
    final bodyFont = AppFonts._bodyTheme(locale);

    final textTheme = bodyFont
        .copyWith(
          displayLarge: headlineFont.displayLarge,
          displayMedium: headlineFont.displayMedium,
          displaySmall: headlineFont.displaySmall,
          headlineLarge: headlineFont.headlineLarge,
          headlineMedium: headlineFont.headlineMedium,
          headlineSmall: headlineFont.headlineSmall,
          titleLarge: headlineFont.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          titleMedium: headlineFont.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          titleSmall: headlineFont.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        )
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: headlineFont.titleLarge?.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.creamCard,
        elevation: 6,
        shadowColor: AppColors.maroon.withValues(alpha: 0.18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brightOrange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: headlineFont.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
          elevation: 3,
          shadowColor: AppColors.saffronDeep.withValues(alpha: 0.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.maroon,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.creamCard,
        indicatorColor: AppColors.saffron.withValues(alpha: 0.35),
        elevation: 4,
        labelTextStyle: WidgetStatePropertyAll(
          bodyFont.labelMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.maroon),
    );
  }
}
