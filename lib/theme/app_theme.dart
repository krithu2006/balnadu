import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppColorTheme {
  signature('Balnadu Signature'),
  emerald('Emerald + Gold'),
  royal('Royal Blue + Gold'),
  lotus('Lotus + Deep Green');

  const AppColorTheme(this.label);
  final String label;

  /// Primary, leaf/lotus secondary, gold, background, surface, dark ground,
  /// dark surface. Keep the exact source colors together for theme previews.
  List<Color> get colors => switch (this) {
    signature => const [
      Color(0xFF0F5C5E),
      Color(0xFF5B8A56),
      Color(0xFFE9AD38),
      Color(0xFFFFF8E7),
      Color(0xFFFFFCF3),
      Color(0xFF091F20),
      Color(0xFF133233),
    ],
    emerald => const [
      Color(0xFF075E45),
      Color(0xFF527C43),
      Color(0xFFE3AF41),
      Color(0xFFF8F6E8),
      Color(0xFFFFFDF4),
      Color(0xFF081F18),
      Color(0xFF133529),
    ],
    royal => const [
      Color(0xFF2447AB),
      Color(0xFF506AA3),
      Color(0xFFE4B343),
      Color(0xFFFFFDF5),
      Color(0xFFF7F9FF),
      Color(0xFF09162F),
      Color(0xFF142747),
    ],
    lotus => const [
      Color(0xFF245C4A),
      Color(0xFFD98298),
      Color(0xFFC9A227),
      Color(0xFFFFF8EF),
      Color(0xFFFFFCF7),
      Color(0xFF0B201A),
      Color(0xFF19382D),
    ],
  };

  AppPalette palette(bool dark) {
    final c = colors;
    final legacy = dark ? AppPalette.dark : AppPalette.light;
    Color mix(Color a, Color b, double amount) => Color.lerp(a, b, amount)!;
    final ground = c[dark ? 5 : 3];
    final surface = c[dark ? 6 : 4];
    final primary = dark ? mix(c[0], Colors.white, .66) : c[0];
    final secondary = dark ? mix(c[1], Colors.white, .34) : c[1];
    final gold = dark ? mix(c[2], Colors.white, .22) : c[2];
    final goldText = dark ? gold : const Color(0xFF795608);
    return AppPalette(
      brightness: dark ? Brightness.dark : Brightness.light,
      saffron: secondary,
      saffronDeep: primary,
      maroon: primary,
      maroonDeep: primary,
      maroonSurface: c[0],
      cream: ground,
      creamCard: surface,
      creamWarm: mix(surface, c[2], .06),
      creamTint: mix(ground, c[0], .04),
      ink: dark ? const Color(0xFFF6F3E9) : const Color(0xFF172D2A),
      inkSoft: dark ? const Color(0xFFCAD8D2) : const Color(0xFF495D57),
      inkFaint: dark ? const Color(0xFFAFBFB8) : const Color(0xFF58665F),
      brightOrange: gold,
      primaryFill: c[0],
      gold: gold,
      goldDeep: gold,
      goldText: goldText,
      saffronText: primary,
      softGreen: secondary,
      softGreenDeep: dark ? secondary : c[0],
      softGreenTint: mix(surface, c[1], .10),
      clay: legacy.clay,
      clayTint: legacy.clayTint,
      goldTint: mix(surface, c[2], .18),
      goldTintSoft: mix(surface, c[2], .10),
      violet: dark ? secondary : c[0],
      violetTint: mix(surface, c[1], .10),
      correctText: legacy.correctText,
      wrongText: legacy.wrongText,
      parchment: surface,
      parchmentDeep: mix(ground, c[2], .08),
      shadow: dark ? Colors.black : c[0],
    );
  }
}

/// One complete set of colour roles. The app ships two — [AppPalette.light]
/// and [AppPalette.dark] — and [AppColors] resolves against whichever is
/// active.
///
/// The dark palette is not an inversion of the light one. It keeps the same
/// warm saffron/maroon identity: warm near-black grounds instead of cream,
/// muted maroon and charcoal surfaces, saffron and amber accents that have
/// been lifted so they read against a dark ground, and warm-white text in
/// place of ink. Every foreground/background pair below is checked against
/// WCAG AA (4.5:1 for text, 3:1 for large button labels).
@immutable
class AppPalette {
  final Brightness brightness;

  // Semantic names for new UI. Older storybook names below remain aliases
  // so existing screens can adopt the palette without layout refactors.
  Color get background => cream;
  Color get surface => creamCard;
  Color get primaryAccent => maroon;
  Color get secondaryAccent => softGreen;
  Color get primaryText => ink;
  Color get secondaryText => inkSoft;
  Color get glassGlow => gold;

  // Core storybook palette
  final Color saffron;
  final Color saffronDeep;
  final Color maroon;
  final Color maroonDeep;

  /// Maroon as a *fill* that carries white text — the quiz intro backdrop,
  /// snackbars, the avatar edit dot. It cannot just be [maroon]: on dark that
  /// is a light rose, and white on light rose is unreadable. This stays a
  /// deep, muted maroon in both themes.
  final Color maroonSurface;

  /// Page ground and raised card surface. Named for the light theme's cream,
  /// but in dark they are warm charcoals.
  final Color cream;
  final Color creamCard;

  /// A slightly warmer raised surface than [creamCard] (stat tiles, chips),
  /// and the soft wash the page gradients fade into.
  final Color creamWarm;
  final Color creamTint;

  /// Primary body text, plus two pre-mixed softer tones. [inkSoft] and
  /// [inkFaint] exist because fading [ink] with an alpha is what quietly
  /// breaks contrast — these are tuned to stay above 4.5:1 on both surfaces.
  final Color ink;
  final Color inkSoft;
  final Color inkFaint;

  // Brighter accents for interactive elements
  final Color brightOrange;

  /// Fill for solid primary buttons. Deeper than [brightOrange] so that the
  /// white label on top clears the 3:1 large-text threshold; [brightOrange]
  /// stays as-is for icons and accents that carry no text.
  final Color primaryFill;
  final Color gold;
  final Color goldDeep;

  /// Amber and saffron as *text*. [goldDeep]/[saffronDeep] are tuned to look
  /// right as icons and borders and land near 2:1 against cream, so lettering
  /// gets its own deeper tone on light and the bright one on dark.
  final Color goldText;
  final Color saffronText;
  final Color softGreen;
  final Color softGreenDeep;
  final Color softGreenTint;
  final Color clay;
  final Color clayTint;

  /// Tinted fills for the gold and violet accent cards on Story Detail.
  final Color goldTint;
  final Color goldTintSoft;
  final Color violet;
  final Color violetTint;

  /// Quiz answer feedback. Kept separate from [softGreenDeep]/[clay] because
  /// these are always read as text and need the stronger contrast.
  final Color correctText;
  final Color wrongText;

  // Paper tones for the reader page
  final Color parchment;
  final Color parchmentDeep;

  /// Base colour for drop shadows. Warm maroon on light; plain black on dark,
  /// where a tinted shadow reads as a glow rather than depth.
  final Color shadow;

  const AppPalette({
    required this.brightness,
    required this.saffron,
    required this.saffronDeep,
    required this.maroon,
    required this.maroonDeep,
    required this.maroonSurface,
    required this.cream,
    required this.creamCard,
    required this.creamWarm,
    required this.creamTint,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.brightOrange,
    required this.primaryFill,
    required this.gold,
    required this.goldDeep,
    required this.goldText,
    required this.saffronText,
    required this.softGreen,
    required this.softGreenDeep,
    required this.softGreenTint,
    required this.clay,
    required this.clayTint,
    required this.goldTint,
    required this.goldTintSoft,
    required this.violet,
    required this.violetTint,
    required this.correctText,
    required this.wrongText,
    required this.parchment,
    required this.parchmentDeep,
    required this.shadow,
  });

  static const light = AppPalette(
    brightness: Brightness.light,
    saffron: Color(0xFFF4A259),
    saffronDeep: Color(0xFFE87F3C),
    maroon: Color(0xFF7A2E3D),
    maroonDeep: Color(0xFF5C1F2C),
    maroonSurface: Color(0xFF7A2E3D),
    cream: Color(0xFFFFF8EE),
    creamCard: Color(0xFFFFFDF9),
    creamWarm: Color(0xFFFFF7E9),
    creamTint: Color(0xFFFFF3E0),
    ink: Color(0xFF3B2A2F),
    inkSoft: Color(0xFF6E5C61),
    inkFaint: Color(0xFF7A686C),
    brightOrange: Color(0xFFFF8A3D),
    primaryFill: Color(0xFFE87020),
    gold: Color(0xFFFFC53D),
    goldDeep: Color(0xFFE0A21A),
    goldText: Color(0xFF8A6210),
    saffronText: Color(0xFFB55716),
    softGreen: Color(0xFF5FBF6B),
    softGreenDeep: Color(0xFF2E7D3A),
    softGreenTint: Color(0xFFE1F5E3),
    clay: Color(0xFFC0564F),
    clayTint: Color(0xFFF9E0E0),
    goldTint: Color(0xFFFFE9B7),
    goldTintSoft: Color(0xFFFFF0CC),
    violet: Color(0xFF5C3A8C),
    violetTint: Color(0xFFF1EAF8),
    correctText: Color(0xFF2E6B2B),
    wrongText: Color(0xFF8E332D),
    parchment: Color(0xFFFDF6E6),
    parchmentDeep: Color(0xFFF5E7C9),
    shadow: Color(0xFF7A2E3D),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    saffron: Color(0xFFF7B267),
    saffronDeep: Color(0xFFF0924F),
    // Maroon is a foreground accent far more often than a fill, so on dark it
    // becomes a warm rose that can be read against charcoal.
    maroon: Color(0xFFE79AA2),
    maroonDeep: Color(0xFFF2B7B0),
    maroonSurface: Color(0xFF4A2029),
    cream: Color(0xFF17110E),
    creamCard: Color(0xFF241A16),
    creamWarm: Color(0xFF2A1F19),
    creamTint: Color(0xFF1E1613),
    ink: Color(0xFFF6EADC),
    inkSoft: Color(0xFFC2B2A3),
    inkFaint: Color(0xFFA89789),
    brightOrange: Color(0xFFFF9A52),
    primaryFill: Color(0xFFE0701F),
    gold: Color(0xFFFFCE5C),
    goldDeep: Color(0xFFEEBE55),
    goldText: Color(0xFFEEBE55),
    saffronText: Color(0xFFF0924F),
    softGreen: Color(0xFF6FC97A),
    softGreenDeep: Color(0xFF8AD694),
    softGreenTint: Color(0xFF1C2A1E),
    clay: Color(0xFFE0857E),
    clayTint: Color(0xFF33201F),
    goldTint: Color(0xFF3E301A),
    goldTintSoft: Color(0xFF32281A),
    violet: Color(0xFFC2A8EE),
    violetTint: Color(0xFF251E36),
    correctText: Color(0xFF8FD79A),
    wrongText: Color(0xFFF0A79F),
    // A warm dark paper for the reader — still "paper", just at night.
    parchment: Color(0xFF241C15),
    parchmentDeep: Color(0xFF1B140F),
    shadow: Color(0xFF000000),
  );
}

/// Theme-aware colour lookup.
///
/// Every member is a getter onto the active [AppPalette], so the several
/// hundred `AppColors.x` references across the app follow the theme without
/// each one needing a [BuildContext]. [AppThemeService] owns [palette] and
/// swaps it before the rebuild that repaints the app.
class AppColors {
  AppColors._();

  /// The active palette. [AppThemeService] assigns this; everything else
  /// reads it through the getters below.
  static AppPalette palette = AppPalette.light;

  static bool get isDark => palette.brightness == Brightness.dark;

  static Color get saffron => palette.saffron;
  static Color get saffronDeep => palette.saffronDeep;
  static Color get maroon => palette.maroon;
  static Color get maroonDeep => palette.maroonDeep;
  static Color get maroonSurface => palette.maroonSurface;
  static Color get cream => palette.cream;
  static Color get creamCard => palette.creamCard;
  static Color get creamWarm => palette.creamWarm;
  static Color get creamTint => palette.creamTint;
  static Color get ink => palette.ink;
  static Color get inkSoft => palette.inkSoft;
  static Color get inkFaint => palette.inkFaint;
  static Color get brightOrange => palette.brightOrange;
  static Color get primaryFill => palette.primaryFill;
  static Color get gold => palette.gold;
  static Color get goldDeep => palette.goldDeep;
  static Color get goldText => palette.goldText;
  static const onGold = Color(0xFF172D2A);
  static Color get saffronText => palette.saffronText;

  /// Foreground for text sitting on a saturated status fill (correct/wrong
  /// answer chips). Those fills are dark on light and light on dark, so the
  /// lettering has to flip with them.
  static Color get onStatusFill =>
      isDark ? palette.cream : const Color(0xFFFFFFFF);
  static Color get softGreen => palette.softGreen;
  static Color get softGreenDeep => palette.softGreenDeep;
  static Color get softGreenTint => palette.softGreenTint;
  static Color get clay => palette.clay;
  static Color get clayTint => palette.clayTint;
  static Color get goldTint => palette.goldTint;
  static Color get goldTintSoft => palette.goldTintSoft;
  static Color get violet => palette.violet;
  static Color get violetTint => palette.violetTint;
  static Color get correctText => palette.correctText;
  static Color get wrongText => palette.wrongText;
  static Color get parchment => palette.parchment;
  static Color get parchmentDeep => palette.parchmentDeep;
  static Color get shadow => palette.shadow;

  // ---------------------------------------------------------------------
  // Liquid glass
  //
  // Derived from the palette above rather than added to it: the frosted
  // treatment sits *on top of* the saffron/maroon/cream identity instead of
  // introducing colours of its own. Every value here is either an existing
  // role at reduced opacity or plain white used as light.
  //
  // Legibility note: [cream] (page) and [creamCard] (surface) are only a few
  // percent apart in both themes, so blending a surface toward the page
  // barely moves the colour underneath text. Measured worst case is ~10.9:1
  // for [ink] on the lightest glass fill and ~13.6:1 on the darkest — both
  // far above the 4.5:1 AA threshold, which is why these opacities are safe.
  // ---------------------------------------------------------------------

  /// Blur radius for chrome that floats over arbitrary, changing content.
  /// Only used where the thing behind actually moves — see [GlassSurface].
  static const double glassBlur = 22;

  /// Softer blur for transient overlays (dialogs, sheets), which sit closer
  /// to the content they cover.
  static const double glassBlurOverlay = 18;

  /// Standard translucent surface fill, for cards resting on the page. Keep
  /// this in the same 40–55% range as the tuned Comic Reader glass; surfaces
  /// over busy content can opt into [glassFillStrong].
  static Color get glassFill =>
      palette.creamCard.withValues(alpha: isDark ? 0.48 : 0.54);

  /// Denser fill for chrome that can end up over full-bleed artwork or
  /// scrolling content, where the extra opacity buys back contrast.
  static Color get glassFillStrong =>
      palette.creamCard.withValues(alpha: isDark ? 0.62 : 0.68);

  /// The lit rim of a pane of glass. Bright on light, where it reads as a
  /// specular edge; restrained on dark, where a bright rim reads as glow.
  static Color get glassBorder => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.10)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.72);

  /// A brighter top rim that catches light like a curved glass edge. The
  /// remaining sides keep the quieter [glassBorder] so cards do not look
  /// outlined in a flat uniform stroke.
  static Color get glassSpecular => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.24)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.90);

  /// Top-left highlight of the sheen gradient; fades to transparent.
  static Color get glassSheen => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.06)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.16);

  /// Floating-above-the-page shadow. Deeper on dark, where a soft shadow is
  /// the only thing separating one warm charcoal from another.
  static List<BoxShadow> get glassShadow => [
    BoxShadow(
      color: palette.shadow.withValues(alpha: isDark ? 0.38 : 0.10),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  /// A lifted variant for chrome and overlays that sit above everything.
  static List<BoxShadow> get glassShadowLifted => [
    BoxShadow(
      color: palette.shadow.withValues(alpha: isDark ? 0.55 : 0.16),
      blurRadius: 26,
      offset: const Offset(0, 10),
    ),
  ];
}

/// Fixed colours for comic artwork and the existing dark reader chrome.
///
/// The reader now uses [AppColors] for its light-theme chrome. These values
/// preserve the original night-stage appearance when dark mode is active,
/// while the caption boxes and speech bubbles remain fixed: they sit directly
/// on artwork, so a light frosted fill with dark lettering is the readable
/// choice in either app theme. Keeping those overlay colours fixed also means
/// a theme switch cannot disturb their geometry or visual treatment.
class ComicInk {
  ComicInk._();

  /// Night-only stage and chrome values, retained for the dark theme.
  static Color get stage => AppColors.cream;

  /// Cream used for chrome that has to read against the stage: the app bar
  /// title, page indicator, nav button faces.
  static Color get chrome => AppColors.ink;
  static Color get chromeAccent => AppColors.saffron;
  static Color get chromeAccentDeep => AppColors.saffronDeep;
  static Color get chromeGold => AppColors.gold;
  static Color get navFace => AppColors.creamCard;
  static Color get navFaceDeep => AppColors.parchmentDeep;
  static Color get navIcon => AppColors.ink;

  /// Narration boxes and speech bubbles, and the lettering inside them.
  static const captionFill = Color(0xFFFDF6E6);
  static const bubbleFill = Color(0xFFFFFFFF);
  static const lettering = Color(0xFF3B2A2F);
  static const letteringName = Color(0xFF7A2E3D);

  /// Placeholder art tints, used only when a page file is missing.
  static const placeholderA = Color(0xFFF4A259);
  static const placeholderB = Color(0xFF7A2E3D);
  static const placeholderC = Color(0xFF3B2A2F);
  static const placeholderD = Color(0xFFE87F3C);
  static const placeholderE = Color(0xFF5C1F2C);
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

  /// [dyslexic] swaps in Atkinson Hyperlegible — a typeface designed by the
  /// Braille Institute for readers with low vision and dyslexia, with wide,
  /// distinct letterforms. It has no Devanagari or Kannada glyphs, so
  /// Kannada text ignores the flag and keeps Noto Sans Kannada; Hindi keeps
  /// its own Devanagari-capable Nunito rather than Atkinson too, since
  /// Atkinson only covers Latin script.
  static TextStyle body(
    Locale? locale, {
    TextStyle? base,
    bool dyslexic = false,
  }) {
    if (isKannada(locale)) return GoogleFonts.notoSansKannada(textStyle: base);
    if (dyslexic && (locale == null || locale.languageCode == 'en')) {
      return GoogleFonts.atkinsonHyperlegible(textStyle: base);
    }
    return GoogleFonts.nunito(textStyle: base);
  }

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

  static ThemeData get dark =>
      forLocale(const Locale('en', 'US'), AppPalette.dark);

  /// Builds the theme from an explicit [palette] rather than reading
  /// [AppColors], so a theme can be constructed for a brightness that is not
  /// the active one without the two disagreeing.
  static ThemeData forLocale(Locale? locale, [AppPalette? palette]) {
    final p = palette ?? AppPalette.light;
    final isDark = p.brightness == Brightness.dark;

    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.saffron,
        brightness: p.brightness,
        primary: p.saffronDeep,
        secondary: p.maroon,
        surface: p.creamCard,
        onSurface: p.ink,
        error: p.clay,
      ),
      scaffoldBackgroundColor: p.cream,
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
        .apply(bodyColor: p.ink, displayColor: p.ink);

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: headlineFont.titleLarge?.copyWith(
          color: p.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.creamCard,
        elevation: 6,
        shadowColor: p.shadow.withValues(alpha: isDark ? 0.55 : 0.18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primaryFill,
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
          shadowColor: p.saffronDeep.withValues(alpha: 0.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.maroon,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.creamCard,
        indicatorColor: p.saffron.withValues(alpha: isDark ? 0.28 : 0.35),
        elevation: 4,
        labelTextStyle: WidgetStatePropertyAll(
          bodyFont.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: p.ink,
          ),
        ),
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: p.maroon)),
      ),
      iconTheme: IconThemeData(color: p.maroon),
      // Surfaces Material creates on our behalf. Without these a dialog or
      // sheet keeps Material's own default and stays light in dark mode.
      dialogTheme: DialogThemeData(
        backgroundColor: p.creamCard,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.cream,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.creamCard,
        surfaceTintColor: Colors.transparent,
        textStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.maroonDeep,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? p.cream : Colors.white,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.ink.withValues(alpha: isDark ? 0.16 : 0.12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: p.inkFaint),
        filled: true,
        fillColor: p.creamCard,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.saffronDeep,
        linearTrackColor: p.ink.withValues(alpha: 0.12),
      ),
    );
  }
}

/// Fixed optical/art pigments, centralized without changing their values.
class UiPigments {
  UiPigments._();
  static const clear = Color(0x00000000);
  static Color get comicLeafClear =>
      AppColors.softGreenTint.withValues(alpha: 0);
  static Color get comicEdgeClear => AppColors.saffron.withValues(alpha: 0);
  static const lightShadow = Color(0x12000000);
  static Color get comicHaloEdge =>
      AppColors.saffronDeep.withValues(alpha: 0x16 / 255);
  static const imageScrimMiddle = Color(0x22000000);
  static Color get comicLeafWash =>
      AppColors.softGreenDeep.withValues(alpha: 0x2B / 255);
  static Color get comicPanelHighlight =>
      AppColors.creamCard.withValues(alpha: 0x30 / 255);
  static Color get comicHalo => AppColors.gold.withValues(alpha: 0x36 / 255);
  static Color get comicWarmWash =>
      AppColors.gold.withValues(alpha: 0x38 / 255);
  static const iconShadow = Color(0x55000000);
  static const deepShadow = Color(0x82000000);
  static const imageBadgeFill = Color(0xB51A1813);
  static Color get comicEdgeGlow =>
      AppColors.gold.withValues(alpha: 0xBF / 255);
  static Color get comicHeaderBottom =>
      AppColors.cream.withValues(alpha: 0xCF / 255);
  static Color get comicHeaderMiddle =>
      AppColors.creamCard.withValues(alpha: 0xD1 / 255);
  static Color get comicHeaderTop =>
      AppColors.maroonSurface.withValues(alpha: 0xD9 / 255);
  static const imageScrimBottom = Color(0xEE090806);
  static Color get comicStageBottom => AppColors.cream;
  static Color get comicStageGreen => AppColors.softGreenTint;
  static Color get quoteDarkBottom => AppColors.cream;
  static Color get comicPanelBottom => AppColors.cream;
  static Color get quoteDarkMiddle => AppColors.creamCard;
  static Color get comicStageMiddle => AppColors.creamCard;
  static Color get quoteDarkTop => AppColors.creamWarm;
  static Color get comicPanelTop => AppColors.creamCard;
  static Color get comicStageTop => AppColors.maroonSurface;
  static Color get sageLight => AppColors.softGreenDeep;
  static Color get lavenderLight => AppColors.violet;
  static Color get sageDark => AppColors.softGreen;
  static Color get lavenderDark => AppColors.violet;
  static Color get quoteLightBottom => AppColors.goldTint;
  static const shareAmber = Color(0xFFF3B77A);
  static Color get quoteLightMiddle => AppColors.goldTintSoft;
  static const onImage = Color(0xFFF8EFE1);
  static const shareGold = Color(0xFFFAD9A8);
  static Color get comicButtonBottom => AppColors.goldDeep;
  static Color get comicButtonTop => AppColors.gold;
  static const sharePaper = Color(0xFFFFF3DF);
  static Color get quoteLightTop => AppColors.creamWarm;
}
