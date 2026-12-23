import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Stable theme identities. Legacy persisted names are resolved on load.
enum AppColorTheme {
  signature('Balnadu Signature'),
  peacock('Peacock'),
  forest('Forest'),
  lotus('Lotus'),
  mango('Mango'),
  ruby('Ruby'),
  amethyst('Amethyst'),
  ocean('Ocean');

  const AppColorTheme(this.label);
  final String label;
  String get moodKey => 'theme_mood_$name';

  static AppColorTheme fromStored(String? value) => switch (value) {
    'signature' || 'Balnadu Signature' => signature,
    'royal' || 'Royal Blue + Gold' || 'peacock' || 'Peacock' => peacock,
    'emerald' || 'Emerald + Gold' || 'forest' || 'Forest' => forest,
    'lotus' || 'Lotus + Deep Green' || 'Lotus' => lotus,
    'ruby' || 'Ruby' || 'marigold' || 'Marigold' => ruby,
    'amethyst' || 'Amethyst' => amethyst,
    'mango' ||
    'Mango' ||
    'aurora' ||
    'Aurora' ||
    'sandalwood' ||
    'Sandalwood' => mango,
    'ocean' || 'Ocean' || 'monsoon' || 'Monsoon' => ocean,
    _ => signature,
  };

  /// Each brightness has authored foregrounds and fills. Only subtle surface
  /// washes are mixed; foreground accents never use a shared whitening rule.
  AppPalette palette(bool dark) {
    final c = switch ((this, dark)) {
      (signature, false) => const _ThemeTones(
        background: 0xFFFFF9F0,
        surface: 0xFFFFFDF8,
        variant: 0xFFF5EAD8,
        text: 0xFF38251E,
        muted: 0xFF6C5145,
        faint: 0xFF765D4E,
        button: 0xFF996300,
        primary: 0xFF915E00,
        secondary: 0xFF246C60,
        accent: 0xFFE5A92D,
        accentText: 0xFF805500,
        onAccent: 0xFF38251E,
      ),
      (signature, true) => const _ThemeTones(
        background: 0xFF2B2521,
        surface: 0xFF3A3029,
        variant: 0xFF45392F,
        text: 0xFFFFF0D8,
        muted: 0xFFE0C5AC,
        faint: 0xFFD5BBA3,
        button: 0xFF996300,
        primary: 0xFFE4B64F,
        secondary: 0xFF8FD6BF,
        accent: 0xFFE4B64F,
        accentText: 0xFFE4B64F,
        onAccent: 0xFF17110E,
      ),
      (peacock, false) => const _ThemeTones(
        background: 0xFFF1FBFC,
        surface: 0xFFFFFFFF,
        variant: 0xFFDCF4F5,
        text: 0xFF12313B,
        muted: 0xFF3F616B,
        faint: 0xFF496A72,
        button: 0xFF007570,
        primary: 0xFF006D69,
        secondary: 0xFF235FC3,
        accent: 0xFF37BEB8,
        accentText: 0xFF006762,
        onAccent: 0xFF12313B,
      ),
      (peacock, true) => const _ThemeTones(
        background: 0xFF203039,
        surface: 0xFF2B3E48,
        variant: 0xFF324954,
        text: 0xFFE8FFFE,
        muted: 0xFFB7DCDD,
        faint: 0xFFA9CED2,
        button: 0xFF007570,
        primary: 0xFF42D6CF,
        secondary: 0xFFA4BEFF,
        accent: 0xFF42D6CF,
        accentText: 0xFF42D6CF,
        onAccent: 0xFF07151F,
      ),
      (forest, false) => const _ThemeTones(
        background: 0xFFF3FBF3,
        surface: 0xFFFFFFFF,
        variant: 0xFFDFF3E2,
        text: 0xFF173822,
        muted: 0xFF45654D,
        faint: 0xFF4C6450,
        button: 0xFF237B36,
        primary: 0xFF207334,
        secondary: 0xFF3D703E,
        accent: 0xFF72C95F,
        accentText: 0xFF28682C,
        onAccent: 0xFF173822,
      ),
      (forest, true) => const _ThemeTones(
        background: 0xFF253128,
        surface: 0xFF303E32,
        variant: 0xFF394A3B,
        text: 0xFFECFBEF,
        muted: 0xFFC6E2CC,
        faint: 0xFFB2CEB8,
        button: 0xFF237B36,
        primary: 0xFF66D17A,
        secondary: 0xFFB2DBAC,
        accent: 0xFF66D17A,
        accentText: 0xFF66D17A,
        onAccent: 0xFF09170F,
      ),
      (lotus, false) => const _ThemeTones(
        background: 0xFFFFF5F9,
        surface: 0xFFFFFFFF,
        variant: 0xFFFBE2EC,
        text: 0xFF482039,
        muted: 0xFF765069,
        faint: 0xFF79576C,
        button: 0xFFBA2863,
        primary: 0xFFAF255E,
        secondary: 0xFF29756B,
        accent: 0xFFF47FA8,
        accentText: 0xFF9D2355,
        onAccent: 0xFF482039,
      ),
      (lotus, true) => const _ThemeTones(
        background: 0xFF342731,
        surface: 0xFF42333D,
        variant: 0xFF4D3B46,
        text: 0xFFFFF0F6,
        muted: 0xFFF0CCD7,
        faint: 0xFFE7C3D0,
        button: 0xFFBA2863,
        primary: 0xFFFA91B4,
        secondary: 0xFF78C4B4,
        accent: 0xFFFA91B4,
        accentText: 0xFFFA91B4,
        onAccent: 0xFF1B0D17,
      ),
      (mango, false) => const _ThemeTones(
        background: 0xFFFFF9EA,
        surface: 0xFFFFFFFF,
        variant: 0xFFFFF0C7,
        text: 0xFF422809,
        muted: 0xFF70542A,
        faint: 0xFF74572F,
        button: 0xFFB55A00,
        primary: 0xFFA74E00,
        secondary: 0xFF276B75,
        accent: 0xFFFFB832,
        accentText: 0xFF8B4A00,
        onAccent: 0xFF422809,
      ),
      (mango, true) => const _ThemeTones(
        background: 0xFF302A20,
        surface: 0xFF403527,
        variant: 0xFF4C3E2C,
        text: 0xFFFFF3D9,
        muted: 0xFFEDD2A5,
        faint: 0xFFDFC08D,
        button: 0xFFB55A00,
        primary: 0xFFFF9829,
        secondary: 0xFF93D7DD,
        accent: 0xFFFF9829,
        accentText: 0xFFFF9829,
        onAccent: 0xFF1A1207,
      ),
      (ruby, false) => const _ThemeTones(
        background: 0xFFFFF4F5,
        surface: 0xFFFFFFFF,
        variant: 0xFFFCE0E3,
        text: 0xFF421923,
        muted: 0xFF71404B,
        faint: 0xFF76505A,
        button: 0xFFC8233D,
        primary: 0xFFB81E36,
        secondary: 0xFF945B30,
        accent: 0xFFEF6173,
        accentText: 0xFF9E1932,
        onAccent: 0xFF421923,
      ),
      (ruby, true) => const _ThemeTones(
        background: 0xFF30252B,
        surface: 0xFF3F3038,
        variant: 0xFF493942,
        text: 0xFFFFEDEF,
        muted: 0xFFE8BCC5,
        faint: 0xFFD7A7B2,
        button: 0xFFC8233D,
        primary: 0xFFFF929F,
        secondary: 0xFFE6AC72,
        accent: 0xFFFF929F,
        accentText: 0xFFFF929F,
        onAccent: 0xFF18090D,
      ),
      (amethyst, false) => const _ThemeTones(
        background: 0xFFF8F5FF,
        surface: 0xFFFFFFFF,
        variant: 0xFFECE4FF,
        text: 0xFF31204D,
        muted: 0xFF5F4D75,
        faint: 0xFF68567E,
        button: 0xFF7346CF,
        primary: 0xFF6C3CC6,
        secondary: 0xFFA13BC4,
        accent: 0xFFA77BEE,
        accentText: 0xFF6435B1,
        onAccent: 0xFF28163D,
      ),
      (amethyst, true) => const _ThemeTones(
        background: 0xFF2B283B,
        surface: 0xFF383248,
        variant: 0xFF423B53,
        text: 0xFFF7EEFF,
        muted: 0xFFD9C7EB,
        faint: 0xFFCAB6DE,
        button: 0xFF7346CF,
        primary: 0xFFC3A0FF,
        secondary: 0xFFE4ACF4,
        accent: 0xFFC3A0FF,
        accentText: 0xFFC3A0FF,
        onAccent: 0xFF100C20,
      ),
      (ocean, false) => const _ThemeTones(
        background: 0xFFF2F8FF,
        surface: 0xFFFFFFFF,
        variant: 0xFFDFEDFF,
        text: 0xFF142B48,
        muted: 0xFF415D7A,
        faint: 0xFF4C6380,
        button: 0xFF246BD8,
        primary: 0xFF1D60C6,
        secondary: 0xFF086C72,
        accent: 0xFF66B5F5,
        accentText: 0xFF195BAE,
        onAccent: 0xFF142B48,
      ),
      (ocean, true) => const _ThemeTones(
        background: 0xFF222E3E,
        surface: 0xFF2E3C4F,
        variant: 0xFF35465B,
        text: 0xFFECF5FF,
        muted: 0xFFBDD5EF,
        faint: 0xFFABC6E4,
        button: 0xFF246BD8,
        primary: 0xFF8BBDFF,
        secondary: 0xFF8BDFD6,
        accent: 0xFF8BBDFF,
        accentText: 0xFF8BBDFF,
        onAccent: 0xFF07111E,
      ),
    };
    final ground = Color(c.background);
    final surface = Color(c.surface);
    final primary = Color(c.primary);
    final secondary = Color(c.secondary);
    final accent = Color(c.accent);
    final reward = switch (this) {
      signature => Color(dark ? 0xFFC9B6EE : 0xFF705393),
      peacock => Color(dark ? 0xFFF0C58D : 0xFF875717),
      forest => Color(dark ? 0xFFFFBC9B : 0xFF994B2D),
      lotus => Color(dark ? 0xFFD7BAF5 : 0xFF78519A),
      mango => Color(dark ? 0xFFFFB3A4 : 0xFF9B4434),
      ruby => Color(dark ? 0xFF9ED9D0 : 0xFF246D64),
      amethyst => Color(dark ? 0xFF9BDAD3 : 0xFF286D69),
      ocean => Color(dark ? 0xFFFFC197 : 0xFF925125),
    };
    final status = dark ? AppPalette.dark : AppPalette.light;
    Color wash(Color color, double amount) =>
        Color.lerp(surface, color, amount)!;
    return AppPalette(
      identity: this,
      brightness: dark ? Brightness.dark : Brightness.light,
      saffron: accent,
      saffronDeep: primary,
      maroon: primary,
      maroonDeep: primary,
      maroonSurface: Color(c.button),
      cream: ground,
      creamCard: surface,
      creamWarm: Color(c.variant),
      creamTint: Color.lerp(ground, primary, .04)!,
      ink: Color(c.text),
      inkSoft: Color(c.muted),
      inkFaint: Color(c.faint),
      brightOrange: this == signature
          ? Color(dark ? 0xFFFFAD98 : 0xFFA94837)
          : accent,
      primaryFill: Color(c.button),
      gold: accent,
      goldDeep: accent,
      goldText: Color(c.accentText),
      onHighlight: Color(c.onAccent),
      saffronText: primary,
      softGreen: secondary,
      softGreenDeep: secondary,
      softGreenTint: wash(secondary, dark ? .06 : .10),
      clay: status.clay,
      clayTint: status.clayTint,
      goldTint: wash(accent, dark ? .08 : .18),
      goldTintSoft: wash(accent, .10),
      violet: reward,
      violetTint: wash(reward, .06),
      correctText: status.correctText,
      wrongText: status.wrongText,
      parchment: surface,
      parchmentDeep: Color.lerp(ground, accent, .08)!,
      shadow: dark ? Colors.black : Color(c.button),
    );
  }
}

/// Named source roles prevent positional swatch values from leaking into UI.
class _ThemeTones {
  final int background, surface, variant, text, muted, faint;
  final int button, primary, secondary, accent, accentText, onAccent;

  const _ThemeTones({
    required this.background,
    required this.variant,
    required this.surface,
    required this.text,
    required this.muted,
    required this.faint,
    required this.button,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.accentText,
    required this.onAccent,
  });
}

/// Complete semantic palette, with storybook aliases for existing screens.
/// The static light/dark palettes remain fallbacks for standalone callers;
/// the app uses the selected family's explicitly authored light/dark pair.
@immutable
class AppPalette {
  final Brightness brightness;

  // Semantic names for new UI. Older storybook names below remain aliases
  // so existing screens can adopt the palette without layout refactors.
  Color get background => cream;
  Color get surface => creamCard;
  Color get surfaceVariant => creamWarm;
  Color get primaryAccent => maroon;
  Color get secondaryAccent => softGreen;
  Color get primaryText => ink;
  Color get secondaryText => inkSoft;
  Color get glassGlow => gold;
  Color get highlight => gold;
  Color get highlightText => goldText;
  Color get buttonFill => primaryFill;
  Color get onButton => const Color(0xFFFFFFFF);
  final Color onHighlight;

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

  final AppColorTheme identity;

  const AppPalette({
    this.identity = AppColorTheme.signature,
    required this.brightness,
    this.onHighlight = const Color(0xFF172D2A),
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
    cream: Color(0xFF201915),
    creamCard: Color(0xFF30241F),
    creamWarm: Color(0xFF3C2C25),
    creamTint: Color(0xFF29201B),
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
  static Color get onGold => palette.onHighlight;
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
  // Text roles are checked against every authored surface in color_theme_test.
  // Chrome uses a denser fill because artwork can pass behind it.
  // ---------------------------------------------------------------------

  /// Blur radius for chrome that floats over arbitrary, changing content.
  /// Only used where the thing behind actually moves — see [GlassSurface].
  static const double glassBlur = 16;

  /// Transient overlays separate from live content with a little more frost.
  static const double glassBlurOverlay = 20;

  /// Standard translucent surface fill for cards resting on the page.
  /// Dark glass keeps enough of the raised surface tint to separate from the
  /// background without a large shadow.
  static Color get glassFill =>
      palette.creamCard.withValues(alpha: isDark ? 0.88 : 0.78);

  /// Denser fill for chrome that can end up over full-bleed artwork or
  /// scrolling content, where the extra opacity buys back contrast.
  static Color get glassFillStrong =>
      palette.creamCard.withValues(alpha: isDark ? 0.88 : 0.80);

  /// Translucent floating material; ordinary content cards retain their fill.
  static Color get glassFloatingFill =>
      palette.creamCard.withValues(alpha: isDark ? .88 : .32);
  static double get glassFloatingMaxAlpha => isDark ? 1 : .38;
  static Color get glassFloatingRim => isDark
      ? glassBorder
      : Color.lerp(
          palette.creamCard,
          glassSpecular,
          .65,
        )!.withValues(alpha: .65);

  /// The lit rim of a pane of glass. Bright on light, where it reads as a
  /// specular edge; restrained on dark, where a bright rim reads as glow.
  static Color get glassBorder => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.13)
      : palette.primaryAccent.withValues(alpha: 0.13);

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

  /// Low elevation for ordinary cards; the surface tint and border do most
  /// of the work in dark mode.
  static List<BoxShadow> get glassShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.055),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];

  /// Modest elevation for floating chrome and overlays.
  static List<BoxShadow> get glassShadowLifted => [
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.09),
      blurRadius: 22,
      offset: const Offset(0, 6),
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

/// Locale-aware typography: Baloo 2 / Nunito for English, Baloo 2 / Noto Sans
/// Devanagari for Hindi and Baloo Tamma 2 / Noto Sans Kannada for Kannada.
class AppFonts {
  static void registerFontLicenses() {
    const families = {
      'AtkinsonHyperlegible': 'Atkinson Hyperlegible',
      'Baloo2': 'Baloo 2',
      'BalooTamma2': 'Baloo Tamma 2',
      'Bangers': 'Bangers',
      'Lora': 'Lora',
      'NotoSansDevanagari': 'Noto Sans Devanagari',
      'NotoSansKannada': 'Noto Sans Kannada',
      'Nunito': 'Nunito',
    };
    LicenseRegistry.addLicense(() async* {
      for (final family in families.entries) {
        final license = await rootBundle.loadString(
          'assets/fonts/${family.key}-OFL.txt',
        );
        yield LicenseEntryWithLineBreaks([family.value], license);
      }
    });
  }

  static bool isKannada(Locale? locale) => locale?.languageCode == 'kn';

  static String _displayFamily(Locale? locale) =>
      isKannada(locale) ? 'BalooTamma2' : 'Baloo2';

  static String _bodyFamily(Locale? locale, {bool dyslexic = false}) =>
      switch (locale?.languageCode) {
        'kn' => 'NotoSansKannada',
        'hi' => 'NotoSansDevanagari',
        'en' || null when dyslexic => 'AtkinsonHyperlegible',
        _ => 'Nunito',
      };

  static TextStyle display(Locale? locale, {TextStyle? base}) =>
      (base ?? const TextStyle()).copyWith(fontFamily: _displayFamily(locale));

  /// Atkinson Hyperlegible is used only for English. Kannada and Hindi keep
  /// their full native-script glyph sets when this preference is enabled.
  static TextStyle body(
    Locale? locale, {
    TextStyle? base,
    bool dyslexic = false,
  }) => (base ?? const TextStyle()).copyWith(
    fontFamily: _bodyFamily(locale, dyslexic: dyslexic),
  );

  static TextStyle serif(TextStyle base) => base.copyWith(fontFamily: 'Lora');

  /// Lora has no Kannada or Devanagari glyphs. Those locales use their body
  /// family with the same italic styling.
  static TextStyle quote(Locale? locale, {TextStyle? base}) {
    final italic = (base ?? const TextStyle()).copyWith(
      fontStyle: FontStyle.italic,
    );
    return locale == null || locale.languageCode == 'en'
        ? serif(italic)
        : body(locale, base: italic);
  }

  static TextTheme _displayTheme(Locale? locale) =>
      ThemeData.light().textTheme.apply(fontFamily: _displayFamily(locale));

  static TextTheme _bodyTheme(Locale? locale) =>
      ThemeData.light().textTheme.apply(fontFamily: _bodyFamily(locale));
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
        primary: p.buttonFill,
        onPrimary: p.onButton,
        secondary: p.highlight,
        onSecondary: p.onHighlight,
        surface: p.creamCard,
        onSurface: p.ink,
        onSurfaceVariant: p.inkSoft,
        outline: p.inkFaint,
        outlineVariant: p.ink.withValues(alpha: .14),
        surfaceContainerHighest: p.surfaceVariant,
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
        elevation: 0,
        shadowColor: p.shadow.withValues(alpha: .08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.primaryAccent.withValues(alpha: .12)),
        ),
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
          minimumSize: const Size(48, 48),
          elevation: 0,
          shadowColor: Colors.transparent,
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
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.primaryAccent.withValues(alpha: .18)),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.creamCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          side: BorderSide(color: p.primaryAccent.withValues(alpha: .14)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.creamCard,
        surfaceTintColor: Colors.transparent,
        textStyle: textTheme.bodyMedium,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
        fillColor: p.surfaceVariant.withValues(alpha: .5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.primaryAccent.withValues(alpha: .18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.primaryAccent, width: 2),
        ),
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
  static Color get comicStageTop => AppColors.creamWarm;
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
