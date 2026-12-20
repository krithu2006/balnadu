import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass.dart';
import '../../../widgets/spring_press_feedback.dart';
import 'grove_atmosphere.dart';
import 'grove_content.dart';

const groveAssets = 'assets/adventure/banyan_grove/';

/// Quantized forest scene image provider sharing decode entries across screens.
ImageProvider groveSceneImage(BuildContext context, String file) {
  final media = MediaQuery.of(context);
  final view = media.size;
  final wide = view.width >= 640 && view.aspectRatio > 1.12;
  final target =
      math.max(view.width * (wide ? 0.65 : 1.0), view.height * 941 / 1672) *
      media.devicePixelRatio;
  final width = ((target / 96).ceil() * 96).clamp(384, 960);
  return ResizeImage.resizeIfNeeded(
    width,
    null,
    AssetImage('$groveTrailAssets$file.webp'),
  );
}

Widget groveSceneArt(
  BuildContext context,
  String file, {
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
}) {
  return Image(
    image: groveSceneImage(context, file),
    fit: fit,
    alignment: alignment,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff1c3a2a), Color(0xff2d543e), Color(0xff162c20)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    ),
  );
}

Widget groveDisplayHeading(
  BuildContext context,
  String text, {
  double size = 30,
  Color color = groveGoldBright,
  TextAlign align = TextAlign.center,
  int maxLines = 2,
  String? languageCode,
}) {
  final locale = languageCode != null
      ? Locale(languageCode)
      : (Localizations.maybeLocaleOf(context) ?? const Locale('en'));
  final base = TextStyle(
    color: color,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1.16,
    shadows: color == groveGoldBright || color == grovePaper
        ? const [
            Shadow(
              color: Color(0xd006140c),
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ]
        : null,
  );
  return Text(
    text,
    textAlign: align,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: locale.languageCode == 'en'
        ? AppFonts.serif(base)
        : AppFonts.display(locale, base: base),
  );
}

/// Floating Liquid Glass upper navigation bar reusing BALNADU's real
/// [GlassSurface.chrome] component — never an opaque AppBar.
class GroveGlassHeader extends StatelessWidget {
  const GroveGlassHeader({
    super.key,
    required this.title,
    required this.backLabel,
    required this.onBack,
    required this.albumLabel,
    required this.onAlbum,
    this.progressDone = 0,
    this.progressTotal = 4,
    this.showProgress = true,
    this.infoLabel,
    this.onInfo,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;
  final String albumLabel;
  final VoidCallback onAlbum;
  final int progressDone;
  final int progressTotal;
  final bool showProgress;
  final String? infoLabel;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final glassFill = const Color(0x62153022);
    final rim = Border.all(color: groveGold.withValues(alpha: 0.44), width: 1);

    return Row(
      children: [
        SpringPressFeedback(
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(24),
            fill: glassFill,
            border: rim,
            boxShadow: const [],
            child: Semantics(
              label: backLabel,
              button: true,
              child: InkWell(
                key: const ValueKey('grove-back'),
                borderRadius: BorderRadius.circular(24),
                onTap: onBack,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: grovePaper,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: GlassSurface.chrome(
              borderRadius: BorderRadius.circular(24),
              fill: glassFill,
              border: rim,
              boxShadow: const [],
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: grovePaper,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (showProgress && progressTotal > 0) ...[
                    const SizedBox(width: 10),
                    Semantics(
                      label: '$progressDone / $progressTotal',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < progressTotal; i++)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < progressDone
                                    ? groveGoldBright
                                    : grovePaper.withValues(alpha: 0.28),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (onInfo != null) ...[
          const SizedBox(width: 6),
          SpringPressFeedback(
            child: GlassSurface.chrome(
              borderRadius: BorderRadius.circular(24),
              fill: glassFill,
              border: rim,
              boxShadow: const [],
              child: Semantics(
                label: infoLabel ?? 'Info',
                button: true,
                child: InkWell(
                  key: const ValueKey('grove-header-info'),
                  borderRadius: BorderRadius.circular(24),
                  onTap: onInfo,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: grovePaper,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 6),
        SpringPressFeedback(
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(24),
            fill: glassFill,
            border: rim,
            boxShadow: const [],
            child: Semantics(
              label: albumLabel,
              button: true,
              child: InkWell(
                key: const ValueKey('grove-header-album'),
                borderRadius: BorderRadius.circular(24),
                onTap: onAlbum,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.auto_stories_outlined,
                    color: grovePaper,
                    size: 21,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Natural carved-gold or forest-ink tactile button with >=48dp touch target.
class GroveButton extends StatelessWidget {
  const GroveButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.leading,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final IconData? leading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = primary
        ? (enabled ? groveInk : const Color(0xff524a38))
        : (enabled ? grovePaper : grovePaper.withValues(alpha: 0.45));
    final radius = BorderRadius.circular(primary ? 18 : 22);

    final button = Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: Ink(
        decoration: BoxDecoration(
          gradient: primary
              ? (enabled
                    ? const LinearGradient(
                        colors: [Color(0xfff5cb7c), Color(0xffdc9f47)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : const LinearGradient(
                        colors: [Color(0x88b8a47b), Color(0x8899865e)],
                      ))
              : LinearGradient(
                  colors: enabled
                      ? const [Color(0xdc214231), Color(0xdc162e22)]
                      : const [Color(0x661f3a2c), Color(0x66162b20)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
          borderRadius: radius,
          border: Border.all(
            color: primary
                ? (enabled ? const Color(0xffffebba) : const Color(0x44ffe4a8))
                : groveGold.withValues(alpha: enabled ? 0.56 : 0.22),
            width: primary ? 1.5 : 1.0,
          ),
          boxShadow: primary && enabled
              ? const [
                  BoxShadow(
                    color: Color(0x5506140c),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          splashColor: groveGoldBright.withValues(alpha: 0.26),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 22,
              vertical: compact ? 8 : 12,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[
                  Icon(leading, size: 19, color: fg),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: fg,
                      fontSize: compact ? 13.5 : 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return enabled ? SpringPressFeedback(child: button) : button;
  }
}

/// Illustrated environmental landmark for the interactive Forest Map.
/// Replaces plain numbered circles with miniature painted depictions of each
/// station's actual physical discovery mechanism (copper shutter, teak slider,
/// amber-ring leaf screen, parting banyan foliage).
class ForestLandmarkNode extends StatelessWidget {
  const ForestLandmarkNode({
    super.key,
    required this.record,
    required this.languageCode,
    required this.explored,
    required this.recalled,
    required this.recommended,
    required this.reducedMotion,
    required this.width,
    required this.onTap,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool explored;
  final bool recalled;
  final bool recommended;
  final bool reducedMotion;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = groveText(record.shortName, languageCode);
    final exploredText = groveText(
      ('explored', 'ನೋಡಲಾಗಿದೆ', 'देखा गया'),
      languageCode,
    );

    return Semantics(
      button: true,
      label: explored
          ? '${record.sequence}. $name — ${groveText(record.lanchhana, languageCode)}, $exploredText'
          : '${record.sequence}. $name',
      child: SpringPressFeedback(
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Miniature handcrafted station frame
                AnimatedContainer(
                  duration: reducedMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  width: 82,
                  height: 76,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: explored
                        ? const RadialGradient(
                            colors: [Color(0xfffff7e4), Color(0xffe9d4a6)],
                            radius: 0.9,
                          )
                        : const LinearGradient(
                            colors: [Color(0xff5e3a20), Color(0xff382111)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(36),
                      topRight: Radius.circular(36),
                      bottomLeft: Radius.circular(14),
                      bottomRight: Radius.circular(14),
                    ),
                    border: Border.all(
                      color: recommended
                          ? groveGoldBright
                          : explored
                          ? groveGold
                          : const Color(0xffb88346),
                      width: recommended ? 3.0 : 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: recommended
                            ? const Color(0x99ffd274)
                            : const Color(0x9006140c),
                        blurRadius: recommended ? 20 : 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (explored)
                        Image.asset(
                          record.assetPath,
                          cacheWidth: 200,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.park_outlined,
                            color: groveTeak,
                          ),
                        )
                      else
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(30),
                            topRight: Radius.circular(30),
                            bottomLeft: Radius.circular(10),
                            bottomRight: Radius.circular(10),
                          ),
                          child: _miniMechanismArt(),
                        ),
                      // Discrete sequence badge pinned neatly at bottom corner
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: explored ? groveVerdigris : groveInk,
                            border: Border.all(color: groveGoldBright, width: 1.4),
                          ),
                          alignment: Alignment.center,
                          child: recalled
                              ? const Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: groveGoldBright,
                                )
                              : Text(
                                  '${record.sequence}',
                                  style: const TextStyle(
                                    color: groveGoldBright,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                // Carved wooden trail nameplate
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xee243e30), Color(0xee12261b)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (recommended || explored)
                          ? groveGold.withValues(alpha: 0.85)
                          : groveGold.withValues(alpha: 0.42),
                    ),
                  ),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: grovePaper,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniMechanismArt() => switch (record.mechanic) {
    StationMechanic.copperShutters => Row(
      children: [
        Expanded(
          child: Image.asset(
            '${groveTrailAssets}shutter.webp',
            cacheWidth: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
        Expanded(
          child: Image.asset(
            '${groveTrailAssets}shutter-right.webp',
            cacheWidth: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ],
    ),
    StationMechanic.woodenSlider => Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          '${groveAssets}wooden_slider_door.webp',
          cacheWidth: 160,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: Image.asset(
              '${groveTrailAssets}knob.webp',
              cacheWidth: 64,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ],
    ),
    StationMechanic.copperScreen => Image.asset(
      '${groveTrailAssets}screen.webp',
      cacheWidth: 160,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    ),
    StationMechanic.foliageCanopy => Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          '${groveAssets}foliage_curtain_left.webp',
          cacheWidth: 160,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        Transform.flip(
          flipX: true,
          child: Image.asset(
            '${groveAssets}foliage_curtain_left.webp',
            cacheWidth: 160,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ],
    ),
  };
}

/// Organic sunlit botanical animal reveal frame (eliminates flat beige box!).
/// Displays an oversized animal illustration with subtle pulsing anatomy
/// hotspot button to toggle secondary observation callout.
class AnimalStudyFrame extends StatelessWidget {
  const AnimalStudyFrame({
    super.key,
    required this.record,
    required this.languageCode,
    this.showSpotlight = false,
    this.onTap,
    this.maxHeight = 290,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool showSpotlight;
  final VoidCallback? onTap;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = (math.max(280.0, maxHeight * record.aspectRatio) * dpr)
        .round()
        .clamp(384, 960);
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);

    final study = DiscoveryRipple(
      active: !showSpotlight,
      reducedMotion: reduce,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          // Soft sunlit radial halo blending seamlessly into forest scenery
          gradient: RadialGradient(
            colors: [
              const Color(0xfffff9eb).withValues(alpha: 0.96),
              const Color(0xfff1e0b8).withValues(alpha: 0.80),
              const Color(0xffd8bc82).withValues(alpha: 0.16),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 0.84, 1.0],
            radius: 0.92,
          ),
          borderRadius: BorderRadius.circular(140),
        ),
        child: AspectRatio(
          aspectRatio: record.aspectRatio,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final spotX = (record.spotlight.dx * bounds.maxWidth - 27)
                  .clamp(0.0, math.max(0.0, bounds.maxWidth - 54))
                  .toDouble();
              final spotY = (record.spotlight.dy * bounds.maxHeight - 27)
                  .clamp(0.0, math.max(0.0, bounds.maxHeight - 54))
                  .toDouble();
              return Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  Image.asset(
                    record.assetPath,
                    cacheWidth: cacheW,
                    fit: BoxFit.contain,
                    semanticLabel: groveText(record.lanchhana, languageCode),
                    errorBuilder: (_, _, _) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.park_outlined,
                            size: 46,
                            color: groveTeak,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            groveText(record.lanchhana, languageCode),
                            style: const TextStyle(
                              color: groveTeak,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Interactive anatomy observation hotspot directly on the ordinary animal
                  Positioned(
                    left: spotX,
                    top: spotY,
                    child: IgnorePointer(
                      child: AnimatedScale(
                        scale: showSpotlight ? 1.0 : 0.72,
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: showSpotlight
                                  ? groveAmber
                                  : groveGold.withValues(alpha: 0.70),
                              width: showSpotlight ? 3.2 : 1.8,
                            ),
                            color: showSpotlight
                                ? const Color(0x30ffcf6e)
                                : const Color(0x18fff2cc),
                          ),
                          child: showSpotlight
                              ? null
                              : const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: groveTeak,
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (showSpotlight)
                    Positioned(
                      right: 6,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: groveInk.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: groveGoldBright),
                        ),
                        child: Text(
                          groveText(record.featureLabel, languageCode),
                          style: const TextStyle(
                            color: groveGoldBright,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );

    if (onTap == null) return study;
    return Semantics(
      button: true,
      label: groveText(record.featureHint, languageCode),
      child: GestureDetector(onTap: onTap, child: study),
    );
  }
}

/// Four genuinely distinct, handcrafted physical discovery mechanisms framed
/// inside carved dark-teak / sandstone forest niches (NO generic beige box!).
class StationRevealStage extends StatefulWidget {
  const StationRevealStage({
    super.key,
    required this.record,
    required this.languageCode,
    required this.revealed,
    required this.onRevealed,
    required this.reducedMotion,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool revealed;
  final VoidCallback onRevealed;
  final bool reducedMotion;

  @override
  State<StationRevealStage> createState() => _StationRevealStageState();
}

class _StationRevealStageState extends State<StationRevealStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 580),
    value: widget.revealed ? 1.0 : 0.0,
  );
  bool _animating = false;

  @override
  void didUpdateWidget(covariant StationRevealStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.id != widget.record.id) {
      _animating = false;
      _open.value = widget.revealed ? 1.0 : 0.0;
    } else if (widget.revealed && _open.value < 1.0 && !_animating) {
      _open.value = 1.0;
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  bool get _reduce =>
      widget.reducedMotion ||
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  Future<void> _triggerReveal({double velocity = 0.0}) async {
    if (_animating || widget.revealed) return;
    if (_reduce) {
      _open.value = 1.0;
      widget.onRevealed();
      return;
    }
    _animating = true;
    try {
      const spring = SpringDescription(mass: 1.0, stiffness: 165, damping: 22);
      await _open
          .animateWith(
            SpringSimulation(
              spring,
              _open.value,
              1.0,
              velocity,
              snapToEnd: true,
            ),
          )
          .orCancel;
      if (mounted) widget.onRevealed();
    } on TickerCanceled {
      // Interrupted safely.
    } finally {
      _animating = false;
    }
  }

  void _dragSlider(double deltaFraction) {
    if (widget.revealed || _animating || _reduce) return;
    _open.value = (_open.value + deltaFraction).clamp(0.0, 1.0);
  }

  void _releaseSlider(double velocityPerSec, double width) {
    if (widget.revealed || _animating) return;
    final normV = (velocityPerSec / math.max(width, 1.0)).clamp(-6.0, 6.0);
    if (_open.value >= 0.36 || normV > 1.2) {
      _triggerReveal(velocity: math.max(0.0, normV));
    } else if (_reduce) {
      _open.value = 0.0;
    } else {
      const spring = SpringDescription(mass: 1.0, stiffness: 220, damping: 24);
      _open.animateWith(
        SpringSimulation(spring, _open.value, 0.0, normV, snapToEnd: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prompt = groveText(widget.record.mechanicPrompt, widget.languageCode);
    final hint = groveText(widget.record.mechanicHint, widget.languageCode);
    final mechanic = widget.record.mechanic;
    final cacheW = (380 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(420, 960);

    return LayoutBuilder(
      builder: (context, bounds) => Semantics(
        label: prompt,
        hint: hint,
        button: true,
        onTap: _triggerReveal,
        child: GestureDetector(
          key: ValueKey('station-mechanic-${widget.record.id}'),
          onTap: _triggerReveal,
          onHorizontalDragUpdate: mechanic == StationMechanic.woodenSlider
              ? (d) => _dragSlider(d.delta.dx / math.max(bounds.maxWidth * 0.72, 180))
              : null,
          onHorizontalDragEnd: mechanic == StationMechanic.woodenSlider
              ? (d) => _releaseSlider(
                  d.velocity.pixelsPerSecond.dx,
                  math.max(bounds.maxWidth * 0.72, 180),
                )
              : null,
          onHorizontalDragCancel: mechanic == StationMechanic.woodenSlider
              ? () {
                  if (!widget.revealed && !_animating) {
                    if (_reduce) {
                      _open.value = 0.0;
                    } else {
                      _open.animateBack(
                        0,
                        duration: const Duration(milliseconds: 220),
                      );
                    }
                  }
                }
              : null,
          child: AspectRatio(
            aspectRatio: 1.08,
            child: Container(
              // Carved dark-teak outer shrine frame (natural material, NOT beige card)
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff5b371e), Color(0xff341d0e), Color(0xff4f2e18)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xffbe8947), width: 2.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xa005120b),
                    blurRadius: 28,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AnimatedBuilder(
                  animation: _open,
                  builder: (_, _) {
                    final t = _open.value;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        // Deep recessed sunlit sanctuary chamber
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                Color.lerp(
                                  const Color(0xff2c1f14),
                                  const Color(0xfffff8e5),
                                  t.clamp(0.0, 1.0),
                                )!,
                                Color.lerp(
                                  const Color(0xff140f0a),
                                  const Color(0xffebd7ab),
                                  t.clamp(0.0, 1.0),
                                )!,
                              ],
                              radius: 0.92,
                            ),
                          ),
                        ),
                        // Underlying high-res ordinary animal illustration
                        // Hidden cleanly at t = 0 so nothing peeks behind shutters!
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Opacity(
                            opacity: ((t - 0.10) / 0.65).clamp(0.0, 1.0),
                            child: Image.asset(
                              widget.record.assetPath,
                              cacheWidth: cacheW,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.park_outlined,
                                size: 64,
                                color: groveTeak,
                              ),
                            ),
                          ),
                        ),
                        // Handcrafted physical reveal layer per station
                        ...switch (mechanic) {
                          StationMechanic.copperShutters => _shutters(t),
                          StationMechanic.woodenSlider => _slider(t),
                          StationMechanic.copperScreen => _screen(t),
                          StationMechanic.foliageCanopy => _canopy(t),
                        },
                        // Floating tactile interaction cue pill before reveal
                        if (t < 0.22)
                          Positioned(
                            left: 14,
                            right: 14,
                            bottom: 12,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: groveInk.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: groveGoldBright.withValues(alpha: 0.82),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      mechanic == StationMechanic.woodenSlider
                                          ? Icons.swipe_right_rounded
                                          : Icons.touch_app_rounded,
                                      color: groveGoldBright,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        prompt,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: grovePaper,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Station 1 — Dual hinged copper leaf shutters with rotating brass latch.
  List<Widget> _shutters(double t) {
    final swing = ((t - 0.14) / 0.86).clamp(0.0, 1.0);
    final turn = (t / 0.22).clamp(0.0, 1.0);
    return [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0022)
                    ..rotateY(-swing * 1.48),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Image.asset(
                      '${groveTrailAssets}shutter.webp',
                      cacheWidth: 420,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Transform(
                  alignment: Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0022)
                    ..rotateY(swing * 1.48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      '${groveTrailAssets}shutter-right.webp',
                      cacheWidth: 420,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (swing < 0.65)
        Center(
          child: Opacity(
            opacity: (1 - swing * 1.55).clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: -0.40 * turn,
              child: SizedBox(
                width: 72,
                height: 46,
                child: Image.asset(
                  '${groveTrailAssets}latch.webp',
                  cacheWidth: 180,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
    ];
  }

  /// Station 2 — Bespoke carved Karnataka teak sliding panel with brass trim
  /// and real carved knob riding inside a bevelled wooden track.
  List<Widget> _slider(double t) {
    return [
      Positioned.fill(
        child: ClipRect(
          child: FractionalTranslation(
            translation: Offset(t * 1.02, 0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  '${groveAssets}wooden_slider_door.webp',
                  cacheWidth: 720,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
                // Soft inner edge shadow giving real panel depth
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.42),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      // Bevelled sliding groove rail & real carved knob attached cleanly
      Positioned(
        left: 20,
        right: 20,
        bottom: 62,
        child: LayoutBuilder(
          builder: (_, bounds) {
            final travel = math.max(0.0, bounds.maxWidth - 52);
            final x = travel * t;
            return SizedBox(
              height: 52,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xdc261309),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: groveGold.withValues(alpha: 0.65),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(color: Colors.black54, blurRadius: 4),
                      ],
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xaa1a0c04),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: Image.asset(
                          '${groveTrailAssets}knob.webp',
                          cacheWidth: 140,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ];
  }

  /// Station 3 — Exquisite verdigris-copper & amber-ring hinged leaf screen
  /// displayed at full aspect ratio (`BoxFit.contain`, zero tip clipping!).
  List<Widget> _screen(double t) {
    return [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateY(-t * 1.48),
            child: Image.asset(
              '${groveTrailAssets}screen.webp',
              cacheWidth: 640,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ];
  }

  /// Station 4 — Bespoke hand-painted banyan/fig leafy curtain pair parting
  /// organically left and right (mirrored single WebP asset, zero duplication).
  /// Outer dense borders meet across the center when closed so the animal
  /// stays fully hidden behind rich leaves before smoothly parting aside.
  List<Widget> _canopy(double t) {
    final fadeCenter = (1.0 - t * 1.35).clamp(0.0, 1.0);
    return [
      Positioned.fill(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Inner lush banyan veil covering the recessed chamber completely at t=0
              if (fadeCenter > 0.01)
                Opacity(
                  opacity: fadeCenter,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(-t * 145, 0),
                          child: Transform.flip(
                            flipX: true,
                            child: Image.asset(
                              '${groveAssets}foliage_curtain_left.webp',
                              height: double.infinity,
                              cacheWidth: 520,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerLeft,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(t * 145, 0),
                          child: Image.asset(
                            '${groveAssets}foliage_curtain_left.webp',
                            height: double.infinity,
                            cacheWidth: 520,
                            fit: BoxFit.cover,
                            alignment: Alignment.centerLeft,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Outer framing banyan arches parting smoothly left and right
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Transform.translate(
                      offset: Offset(-t * 215, -t * 18),
                      child: Transform.rotate(
                        angle: -t * 0.14,
                        alignment: Alignment.topLeft,
                        child: Image.asset(
                          '${groveAssets}foliage_curtain_left.webp',
                          height: double.infinity,
                          cacheWidth: 520,
                          fit: BoxFit.cover,
                          alignment: Alignment.centerLeft,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Transform.translate(
                      offset: Offset(t * 215, -t * 18),
                      child: Transform.rotate(
                        angle: t * 0.14,
                        alignment: Alignment.topRight,
                        child: Transform.flip(
                          flipX: true,
                          child: Image.asset(
                            '${groveAssets}foliage_curtain_left.webp',
                            height: double.infinity,
                            cacheWidth: 520,
                            fit: BoxFit.cover,
                            alignment: Alignment.centerLeft,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
