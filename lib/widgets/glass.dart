import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'spring_press_feedback.dart';
import 'optical_glass.dart';
export 'optical_glass.dart';

/// Compact title chrome; the parent controls available width and text wraps
/// instead of shrinking away the user's accessibility text size.
class GlassTitlePill extends StatelessWidget {
  const GlassTitlePill(this.title, {super.key, this.textKey});
  final String title;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    borderRadius: BorderRadius.circular(24),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    boxShadow: const [],
    child: Text(
      title,
      key: textKey,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontSize: 22,
        height: 1.15,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Quiet color tile for settings, credits and utility rows.
class GlassIconTile extends StatelessWidget {
  const GlassIconTile(this.icon, {super.key, this.color, this.size = 38});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Re-resolve palette roles when a mounted theme changes.
    final accent = color ?? AppColors.maroon;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: .09),
          AppColors.creamCard,
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: accent.withValues(alpha: .12)),
      ),
      child: Icon(icon, color: accent, size: 20),
    );
  }
}

/// Ambient color is confined to the page ground; foreground glass stays clear.
class GlassPageAtmosphere extends StatelessWidget {
  const GlassPageAtmosphere({
    super.key,
    this.child,
    this.palette,
    this.lotusBorder = false,
    this.ornament,
    this.lotusPlacement = LotusPlacement.settings,
    this.lotusWeight = 1,
  });
  final Widget? child;
  final bool lotusBorder;
  final Widget? ornament;
  final LotusPlacement lotusPlacement;
  final double lotusWeight;

  /// An explicit palette keeps pre-login surfaces in sync with their local Theme.
  /// Other pages continue to use the application palette.
  final AppPalette? palette;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        if (ornament == null)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AtmospherePainter(
                  palette ?? AppColors.palette,
                  showFlower: !lotusBorder && ornament == null,
                ),
              ),
            ),
          ),
        if (ornament case final decoration?)
          Positioned.fill(child: decoration)
        else if (lotusBorder)
          Positioned.fill(
            child: GlassLotusOrnament(
              palette: palette,
              placement: lotusPlacement,
              weight: lotusWeight,
            ),
          ),
        ?child,
      ],
    );
  }
}

enum LotusPlacement {
  home,
  search,
  profile,
  settings,
  family,
  detail,
  notifications,
  about,
}

/// Transparent border ornament for an existing glass background.
class GlassLotusOrnament extends StatelessWidget {
  const GlassLotusOrnament({
    super.key,
    this.palette,
    this.placement = LotusPlacement.settings,
    this.weight = 1,
  });

  final LotusPlacement placement;
  final double weight;

  final AppPalette? palette;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            isComplex: true,
            painter: _LotusBorderPainter(
              palette ?? AppColors.palette,
              placement,
              weight,
            ),
          ),
        ),
      ),
    );
  }
}

/// Two broad washes and one quiet flower outline, never a repeated texture.
class _AtmospherePainter extends CustomPainter {
  const _AtmospherePainter(this.palette, {required this.showFlower});
  final AppPalette palette;
  final bool showFlower;
  @override
  void paint(Canvas canvas, Size size) {
    final dark = palette.brightness == Brightness.dark;
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.background);
    for (final wash in [
      (Offset(size.width * .05, size.height * .12), palette.secondaryAccent),
      (Offset(size.width * .95, size.height * .6), palette.violet),
    ]) {
      final radius = size.width * .95;
      canvas.drawCircle(
        wash.$1,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              wash.$2.withValues(alpha: dark ? .065 : .10),
              wash.$2.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: wash.$1, radius: radius)),
      );
    }
    if (!showFlower) return;
    canvas.save();
    canvas.translate(size.width * .88, size.height * .18);
    final ink = Paint()
      ..color = palette.secondaryAccent.withValues(alpha: dark ? .065 : .075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var petal = 0; petal < 8; petal++) {
      canvas.drawOval(const Rect.fromLTWH(-24, -100, 48, 100), ink);
      canvas.rotate(.7853981634);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AtmospherePainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.showFlower != showFlower;
}

/// A pair of quiet corner ornaments that leaves the reading column clear.
class _LotusBorderPainter extends CustomPainter {
  const _LotusBorderPainter(this.palette, this.placement, this.weight);

  final LotusPlacement placement;

  final AppPalette palette;
  final double weight;

  static final _stem = Path()
    ..moveTo(2, 145)
    ..cubicTo(51, 129, 58, 91, 44, 66)
    ..cubicTo(32, 43, 69, 33, 71, 16)
    ..moveTo(45, 69)
    ..quadraticBezierTo(19, 59, 18, 81)
    ..quadraticBezierTo(32, 84, 45, 69)
    ..moveTo(49, 96)
    ..quadraticBezierTo(83, 76, 86, 100)
    ..quadraticBezierTo(67, 111, 49, 96)
    ..moveTo(2, 154)
    ..quadraticBezierTo(59, 149, 69, 121);

  static final _flower = Path()
    ..moveTo(71, 16)
    ..quadraticBezierTo(60, 9, 71, -4)
    ..quadraticBezierTo(82, 9, 71, 16)
    ..quadraticBezierTo(53, 16, 51, 2)
    ..quadraticBezierTo(64, 3, 71, 16)
    ..quadraticBezierTo(89, 16, 91, 2)
    ..quadraticBezierTo(78, 3, 71, 16);

  static final _details = Path()
    ..moveTo(71, 0)
    ..quadraticBezierTo(68, 8, 71, 13)
    ..moveTo(24, 78)
    ..quadraticBezierTo(31, 71, 40, 70)
    ..moveTo(54, 96)
    ..quadraticBezierTo(68, 93, 79, 99);

  static final _diamonds = Path()
    ..addPolygon(const [
      Offset(12, 104.5),
      Offset(14.5, 108),
      Offset(12, 111.5),
      Offset(9.5, 108),
    ], true)
    ..addPolygon(const [
      Offset(24, 115.5),
      Offset(26.5, 119),
      Offset(24, 122.5),
      Offset(21.5, 119),
    ], true)
    ..addPolygon(const [
      Offset(11, 126.5),
      Offset(13.5, 130),
      Offset(11, 133.5),
      Offset(8.5, 130),
    ], true);

  @override
  void paint(Canvas canvas, Size size) {
    final (rightY, leftY, weight, leftScale, rightScale) = switch (placement) {
      LotusPlacement.home => (.46, .76, .69, 1.22, .92),
      LotusPlacement.search => (.16, .70, .83, .87, 1.08),
      LotusPlacement.profile => (.40, .69, .98, 1.16, .80),
      LotusPlacement.settings => (.25, .72, .90, .83, .98),
      LotusPlacement.family => (.37, .65, .93, .92, 1.15),
      LotusPlacement.detail => (.55, .77, .76, .92, 1.10),
      LotusPlacement.notifications => (.22, .70, .84, 1.0, 1.0),
      LotusPlacement.about => (.27, .77, .81, 1.08, .82),
    };
    final opacity =
        (palette.brightness == Brightness.dark ? .12 : .13) *
        weight *
        this.weight;
    final ink = Paint()
      ..color = palette.saffronText.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.45;
    final detailInk = Paint()
      ..color = palette.saffronText.withValues(alpha: opacity * .62)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.1;
    final scale = (size.width / 390).clamp(.75, 1.2).toDouble();
    for (final (x, y, direction, motifScale) in [
      (size.width - 1.0, size.height * rightY, -1.0, rightScale),
      (1.0, size.height * leftY, 1.0, leftScale),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(scale * motifScale * direction, scale * motifScale);
      canvas.drawPath(_stem, ink);
      canvas.drawPath(_flower, ink);
      canvas.drawPath(_details, detailInk);
      canvas.drawPath(_diamonds, detailInk);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LotusBorderPainter oldDelegate) =>
      palette != oldDelegate.palette ||
      placement != oldDelegate.placement ||
      weight != oldDelegate.weight;
}

/// A pane of "liquid glass": a translucent surface with an optional backdrop
/// blur, a soft light sheen across it, a thin lit rim, and a shadow that
/// lifts it off the page.
///
/// ## When the blur is on
///
/// [blurSigma] defaults to 0 — *no* [BackdropFilter]. That is deliberate.
/// A backdrop filter forces a save layer and re-blurs on every frame it is
/// visible, so one per scrolling list item is the fastest way to make a
/// low-end device drop frames. It is worth paying for only where the thing
/// behind the glass actually moves independently of it:
///
///  * chrome that content scrolls underneath (the nav bar, app bars), and
///  * transient overlays that cover live content (dialogs, sheets).
///
/// Cards resting on the page get [blurSigma] 0. They sit on a near-uniform
/// background, so a blur of it would be visually almost identical to the
/// flat translucent fill — the same look, none of the cost. It also avoids
/// stacking a blurred nav bar over a blurred card, which is the specific
/// case that janks.
///
/// Turning it on for a surface is a one-argument change if that trade-off
/// should ever be revisited.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final Lens? lens;
  final double lensStrength;

  /// 0 (the default) means no [BackdropFilter] — see the class docs.
  final double blurSigma;

  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  /// Defaults to [AppColors.glassFill].
  final Color? fill;

  /// Painted over [fill] as a diagonal highlight. Off for surfaces small
  /// enough that a gradient just reads as an uneven colour.
  final bool sheen;

  /// Defaults to a hairline [AppColors.glassBorder] on all sides. Pass a
  /// [Border] with only some sides for chrome (e.g. an app bar's bottom
  /// edge), or `null` for no rim at all.
  final BoxBorder? border;

  /// Defaults to [AppColors.glassShadow]; pass an empty list for none.
  final List<BoxShadow>? boxShadow;

  const GlassSurface({
    super.key,
    required this.child,
    this.lens,
    this.lensStrength = 1,
    this.blurSigma = 0,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
    this.padding,
    this.fill,
    this.sheen = true,
    this.border,
    this.boxShadow,
  });

  /// Chrome that content passes behind: nav bar, app bars. Blurred, denser
  /// fill, lifted shadow.
  const GlassSurface.chrome({
    super.key,
    required this.child,
    this.lens,
    this.lensStrength = 1,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
    this.padding,
    this.fill,
    this.sheen = true,
    this.border,
    this.boxShadow,
  }) : blurSigma = AppColors.glassBlur;

  /// Transient overlays that cover live content: dialogs, bottom sheets.
  const GlassSurface.overlay({
    super.key,
    required this.child,
    this.lens,
    this.lensStrength = 1,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.padding,
    this.fill,
    this.sheen = true,
    this.border,
    this.boxShadow,
  }) : blurSigma = AppColors.glassBlurOverlay;

  @override
  Widget build(BuildContext context) {
    if (lens case final material?) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: boxShadow ?? AppColors.glassShadow,
        ),
        child: OpticalGlass(
          lens: material,
          radius: borderRadius,
          color: fill,
          strength: lensStrength,
          press: SpringPressFeedback.animationOf(context),
          contact: SpringPressFeedback.contactOf(context),
          child: material == Lens.button && border != null
              ? DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: borderRadius,
                    border: border,
                  ),
                  child: _padded,
                )
              : _padded,
        ),
      );
    }
    // Preserve paper, game scenery and other explicitly authored surfaces.
    // Register the inherited theme as a dependency even though the palette
    // itself is resolved through AppColors. This ensures an already-mounted
    // tab (for example Profile behind Settings) repaints its glass surfaces
    // immediately when Light/Dark mode changes.
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final requestedFill = fill ?? AppColors.glassFill;
    // Preserve authored hues. Only blurred light chrome gets a translucency
    // ceiling; zero-blur content cards and dark surfaces keep their density.
    final authoredFill =
        fill ?? (blurSigma > 0 ? AppColors.glassFloatingFill : requestedFill);
    final surfaceFill = blurSigma > 0 && !isDark
        ? authoredFill.withValues(
            alpha: authoredFill.a.clamp(0, AppColors.glassFloatingMaxAlpha),
          )
        : authoredFill;
    // Honor the documented zero-blur card path in both appearances. Chrome
    // and overlays opt into a backdrop filter through their constructors.
    final effectiveBlur = blurSigma;
    // Flutter requires a rounded Border to use one colour on every side.
    // Keep the rim uniform here; the brighter top-edge specular sheen is
    // painted by the gradient immediately inside it.
    final rim =
        border ??
        Border.all(
          color: blurSigma > 0
              ? AppColors.glassFloatingRim
              : AppColors.glassBorder,
          width: 1,
        );
    final defaultShadow = blurSigma > 0
        ? (isDark ? AppColors.glassShadowLifted : AppColors.glassShadow)
        : AppColors.glassShadow;

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(color: surfaceFill, borderRadius: borderRadius),
      child: sheen
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.glassSpecular.withValues(
                      alpha: blurSigma > 0
                          ? (isDark ? .12 : .16)
                          : (isDark ? .045 : .22),
                    ),
                    AppColors.glassSheen.withValues(alpha: isDark ? .012 : .06),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.25, 1],
                ),
              ),
              child: _padded,
            )
          : _padded,
    );

    if (effectiveBlur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: effectiveBlur, sigmaY: effectiveBlur),
        child: surface,
      );
    }

    return Container(
      // The shadow has to sit outside the clip, or it is cropped away.
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: boxShadow ?? defaultShadow,
      ),
      // A foreground decoration paints the rim *over* the clipped fill, so
      // it stays a crisp 1px instead of being half-eaten by the clip.
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: rim,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: CustomPaint(
          foregroundPainter: _GlassTopEdgePainter(
            borderRadius: borderRadius,
            color: isDark
                ? AppColors.glassSpecular.withValues(alpha: .12)
                : AppColors.glassSpecular,
          ),
          child: surface,
        ),
      ),
    );
  }

  Widget get _padded =>
      padding == null ? child : Padding(padding: padding!, child: child);
}

/// Draws the narrow, light-catching top edge that distinguishes the material
/// from a flat translucent tint. It is a painter rather than a mixed-colour
/// [Border] because Flutter rejects differently coloured sides on rounded
/// borders. The painter is clipped by the surrounding [ClipRRect].
class _GlassTopEdgePainter extends CustomPainter {
  final BorderRadius borderRadius;
  final Color color;

  const _GlassTopEdgePainter({required this.borderRadius, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final resolved = borderRadius.resolve(TextDirection.ltr);
    final inset = resolved.topLeft.x.clamp(0.0, size.width / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(Offset(inset, .6), Offset(size.width - inset, .6), paint);
  }

  @override
  bool shouldRepaint(covariant _GlassTopEdgePainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius || oldDelegate.color != color;
}

/// A glass [BoxDecoration], for surfaces that need no backdrop blur (see
/// [GlassSurface] on when that is) and already build their own [Container].
///
/// The fill and its sheen are folded into a single gradient — a
/// [BoxDecoration] cannot carry both a `color` and a `gradient` — which keeps
/// this a drop-in replacement for a plain decoration.
BoxDecoration glassDecoration({
  double radius = 22,
  Color? fill,
  Color? borderColor,
  List<BoxShadow>? boxShadow,
}) {
  final requestedFill = fill ?? AppColors.glassFill;
  final base = requestedFill;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.alphaBlend(
          AppColors.glassSpecular.withValues(
            alpha: AppColors.isDark ? .05 : .34,
          ),
          base,
        ),
        base,
      ],
      stops: const [0, 0.42],
    ),
    // Rounded borders must be uniform; the gradient above supplies the
    // brighter upper rim without triggering a Border.paint assertion.
    border: Border.all(color: borderColor ?? AppColors.glassBorder, width: 1),
    boxShadow: boxShadow ?? AppColors.glassShadow,
  );
}

/// Frosted backing for an [AppBar], for use as its `flexibleSpace`. Keeps the
/// bar's own background transparent and blurs whatever scrolls under it.
class GlassAppBarBackground extends StatelessWidget {
  const GlassAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassSurface.chrome(
      borderRadius: BorderRadius.zero,
      fill: AppColors.glassFillStrong,
      boxShadow: const [],
      // Let the floating chrome dissolve into the page instead of forming a
      // hard divider beneath the toolbar.
      border: Border.all(color: Colors.transparent, width: 0),
      child: const SizedBox.expand(),
    );
  }
}

/// The `AppBar` settings that let [GlassAppBarBackground] show through.
/// Spread into an `AppBar` so every glass bar is configured identically.
AppBar glassAppBar({
  Widget? title,
  List<Widget>? actions,
  Widget? leading,
  double? titleSpacing,
  bool centerTitle = true,
}) => AppBar(
  title: title,
  actions: actions,
  leading: leading,
  titleSpacing: titleSpacing,
  centerTitle: centerTitle,
  backgroundColor: Colors.transparent,
  surfaceTintColor: Colors.transparent,
  shadowColor: Colors.transparent,
  elevation: 0,
  scrolledUnderElevation: 0,
  flexibleSpace: const GlassAppBarBackground(),
);

/// The round liquid-glass back affordance used by full-screen settings and
/// parent-facing pages. It owns the material only; callers may provide a
/// route-specific action or keep the standard `maybePop` behaviour.
class RoundGlassBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  final Key? buttonKey;
  final double size;
  final IconData icon;
  final String? semanticLabel;
  final bool clearMaterial;
  final bool liquidMaterial;
  final double liquidForegroundProtection;
  final bool optical;

  const RoundGlassBackButton({
    super.key,
    this.onTap,
    this.buttonKey,
    this.size = 50,
    this.icon = Icons.arrow_back_rounded,
    this.semanticLabel,
    this.clearMaterial = true,
    this.liquidMaterial = false,
    this.liquidForegroundProtection = 0,
    this.optical = false,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final targetSize = size.clamp(48.0, double.infinity);
    final radius = BorderRadius.circular(targetSize / 2);
    return Semantics(
      button: true,
      label:
          semanticLabel ?? MaterialLocalizations.of(context).backButtonTooltip,
      child: SpringPressFeedback.builder(
        compressionScale: liquidMaterial && size <= 48
            ? .96
            : SpringPressFeedback.pressedScale,
        builder: (context, states) {
          final control = Material(
            color: Colors.transparent,
            child: InkWell(
              key: buttonKey,
              statesController: states,
              borderRadius: radius,
              onTap: onTap ?? () => Navigator.of(context).maybePop(),
              child: SizedBox(
                width: targetSize,
                height: targetSize,
                child: Icon(
                  liquidMaterial && icon == Icons.arrow_back_rounded
                      ? Icons.chevron_left_rounded
                      : icon,
                  color: liquidMaterial
                      ? Theme.of(context).colorScheme.onSurface
                      : AppColors.saffronDeep,
                  size: liquidMaterial ? 26 : size / 2,
                  shadows: liquidMaterial
                      ? LiquidNavigationGlass.foregroundShadows(context)
                      : null,
                ),
              ),
            ),
          );
          if (liquidMaterial) {
            return LiquidNavigationGlass(
              optical: optical,
              borderRadius: radius,
              foregroundProtection: liquidForegroundProtection,
              child: control,
            );
          }
          return GlassSurface(
            blurSigma: clearMaterial ? 18 : AppColors.glassBlur,
            borderRadius: radius,
            padding: EdgeInsets.zero,
            fill: clearMaterial
                ? AppColors.creamCard.withValues(
                    alpha: AppColors.isDark ? .20 : .14,
                  )
                : AppColors.glassFillStrong,
            border: clearMaterial
                ? Border.all(
                    color: AppColors.inkSoft.withValues(
                      alpha: AppColors.isDark ? .26 : .22,
                    ),
                    width: .8,
                  )
                : null,
            boxShadow: clearMaterial ? const [] : null,
            child: control,
          );
        },
      ),
    );
  }
}

/// Navigation-only material. Resting cards and the dock keep
/// their authored surfaces. Blur is clipped to each small independent lens.
class LiquidNavigationGlass extends StatelessWidget {
  const LiquidNavigationGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.strength = 1,
    this.foregroundProtection = 0,
    this.optical = true,
  });
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double strength;

  final double foregroundProtection;
  final bool optical;

  // A small opposing halo keeps glyph edges legible when dark artwork passes
  // under light-mode controls (and vice versa), without tinting the lens more.
  static List<Shadow> foregroundShadows(BuildContext context) => [
    if (ClearNavigation.of(context) ||
        Theme.of(context).brightness == Brightness.light) ...const [
      Shadow(color: Colors.white, blurRadius: 3),
      Shadow(color: Colors.white, blurRadius: 1.5),
    ],
    Shadow(
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.black.withValues(alpha: .8)
          : Colors.white.withValues(alpha: .95),
      blurRadius: 2,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final clear = ClearNavigation.of(context);
    final materialStrength = strength.clamp(0.0, 1.0);
    final tint = theme.colorScheme.surface.withValues(
      alpha:
          (clear
              ? .055
              : dark
              ? .12
              : .10) *
          materialStrength,
    );
    return GlassSurface(
      lens: optical ? Lens.navigation : null,
      lensStrength: materialStrength,
      blurSigma: (clear ? 4.0 : 16.0) * materialStrength,
      borderRadius: borderRadius,
      padding: padding,
      fill: tint,
      sheen: !clear && foregroundProtection > 0,
      border: Border.all(
        color: Colors.white.withValues(
          alpha:
              (clear
                  ? .32
                  : dark
                  ? .22
                  : .48) *
              materialStrength,
        ),
        width: .65 * materialStrength,
      ),
      boxShadow: clear
          ? const []
          : [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: (dark ? .06 : .035) * materialStrength,
                ),
                blurRadius: 8 * materialStrength,
                offset: Offset(0, 2 * materialStrength),
              ),
            ],
      child: !clear && foregroundProtection > 0
          ? CustomPaint(
              painter: _GlassForegroundProtection(
                color: theme.scaffoldBackgroundColor.withValues(
                  alpha: optical
                      ? foregroundProtection * .28
                      : foregroundProtection,
                ),
                round: padding == null,
              ),
              child: child,
            )
          : child,
    );
  }
}

/// Keeps moving text out of the foreground ink area while the outer lens
/// continues to sample the live page. A soft edge avoids a second hard rim.
class _GlassForegroundProtection extends CustomPainter {
  const _GlassForegroundProtection({required this.color, required this.round});

  final Color color;
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(round ? 5 : 2);
    if (bounds.isEmpty) return;
    final radius = Radius.circular(round ? bounds.shortestSide / 2 : 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, radius),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0),
            color,
            color,
            color.withValues(alpha: 0),
          ],
          stops: const [0, .18, .82, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_GlassForegroundProtection oldDelegate) =>
      color != oldDelegate.color || round != oldDelegate.round;
}

/// The single navigation-bar material shared by Home and Story Detail. The
/// [floating] variant preserves Home's inset/floating geometry; the full-width
/// variant preserves Story Detail's existing height while using the same glass
/// surface, border, sheen and blur.
class GlassNavigationBar extends StatelessWidget {
  static const double floatingHeight = 64;
  static const double floatingGap = 12;

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;
  final bool floating;
  final double height;

  const GlassNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.floating = true,
    this.height = floatingHeight,
  });

  NavigationBar _bar() => NavigationBar(
    selectedIndex: selectedIndex,
    onDestinationSelected: onDestinationSelected,
    destinations: destinations,
    height: height,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    shadowColor: Colors.transparent,
    elevation: 0,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
  );

  @override
  Widget build(BuildContext context) {
    if (!floating) {
      return GlassSurface.chrome(
        borderRadius: BorderRadius.zero,
        fill: AppColors.glassFillStrong,
        boxShadow: const [],
        child: _bar(),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, floatingGap),
        child: GlassSurface.chrome(
          borderRadius: const BorderRadius.all(Radius.circular(26)),
          fill: AppColors.glassFillStrong,
          boxShadow: AppColors.glassShadowLifted,
          child: SizedBox(height: height, child: _bar()),
        ),
      ),
    );
  }
}

/// Only wrap chrome which should sample fine detail beneath it.
/// Defaults stay unchanged for shared navigation and other routes.
class ClearNavigation extends InheritedWidget {
  const ClearNavigation({super.key, required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ClearNavigation>() != null;
  @override
  bool updateShouldNotify(ClearNavigation oldWidget) => false;
}
