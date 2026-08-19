import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.padding,
    this.fill,
    this.sheen = true,
    this.border,
    this.boxShadow,
  }) : blurSigma = AppColors.glassBlurOverlay;

  @override
  Widget build(BuildContext context) {
    final rim = border ?? Border.all(color: AppColors.glassBorder, width: 1);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: fill ?? AppColors.glassFill,
        borderRadius: borderRadius,
      ),
      child: sheen
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.glassSheen, Colors.transparent],
                  stops: const [0, 0.62],
                ),
              ),
              child: _padded,
            )
          : _padded,
    );

    if (blurSigma > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: surface,
      );
    }

    return Container(
      // The shadow has to sit outside the clip, or it is cropped away.
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: boxShadow ?? AppColors.glassShadow,
      ),
      // A foreground decoration paints the rim *over* the clipped fill, so
      // it stays a crisp 1px instead of being half-eaten by the clip.
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: rim,
      ),
      child: ClipRRect(borderRadius: borderRadius, child: surface),
    );
  }

  Widget get _padded =>
      padding == null ? child : Padding(padding: padding!, child: child);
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
  final base = fill ?? AppColors.glassFill;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color.alphaBlend(AppColors.glassSheen, base), base],
      stops: const [0, 0.62],
    ),
    border: Border.all(color: borderColor ?? AppColors.glassBorder, width: 1),
    boxShadow: boxShadow ?? AppColors.glassShadow,
  );
}

/// Frosted backing for an [AppBar], for use as its `flexibleSpace`. Keeps the
/// bar's own background transparent and blurs whatever scrolls under it,
/// finishing with a hairline bottom rim rather than an elevation shadow.
class GlassAppBarBackground extends StatelessWidget {
  const GlassAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassSurface.chrome(
      borderRadius: BorderRadius.zero,
      fill: AppColors.glassFillStrong,
      boxShadow: const [],
      border: Border(
        bottom: BorderSide(color: AppColors.glassBorder, width: 1),
      ),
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
