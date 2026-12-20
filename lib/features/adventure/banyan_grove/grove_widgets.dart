import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass.dart';
import '../../../widgets/spring_press_feedback.dart';
import 'grove_atmosphere.dart';
import 'grove_content.dart';
import 'grove_station_stage.dart';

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
    fontFamilyFallback: const [
      'NotoSansKannada',
      'NotoSansDevanagari',
      'Nunito',
    ],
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
    this.progressTotal = 0,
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
    final glassFill = const Color(0x4c143424);
    final rim = Border.all(color: grovePaper.withValues(alpha: 0.34), width: 1);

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
        const SizedBox(width: 6),
        Expanded(
          child: Center(
            child: GlassSurface.chrome(
              borderRadius: BorderRadius.circular(24),
              fill: glassFill,
              border: rim,
              boxShadow: const [],
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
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
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (showProgress && progressTotal > 0) ...[
                    const SizedBox(width: 7),
                    Semantics(
                      label: '$progressDone / $progressTotal',
                      child: progressTotal > 6
                          ? Text(
                              '$progressDone / $progressTotal',
                              style: const TextStyle(color: grovePaper),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < progressTotal; i++)
                                  Container(
                                    width: 6.5,
                                    height: 6.5,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1.5,
                                    ),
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
    final fullName = groveText(record.shortName, languageCode);
    final paren = fullName.indexOf(' (');
    final name = paren > 0 ? fullName.substring(0, paren) : fullName;
    final exploredText = groveText((
      'explored',
      'ನೋಡಲಾಗಿದೆ',
      'देखा गया',
    ), languageCode);

    return Semantics(
      button: true,
      label: explored
          ? '${record.sequence}. $fullName — ${groveText(record.lanchhana, languageCode)}, $exploredText'
          : '${record.sequence}. $fullName',
      child: SpringPressFeedback(
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Organic arched forest-habitat vignette (replaces rigid circular portal button!)
                AnimatedContainer(
                  duration: reducedMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  width: recommended ? 104 : 96,
                  height: recommended ? 96 : 88,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(52),
                      bottom: Radius.circular(18),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        recommended
                            ? groveGoldBright.withValues(alpha: 0.72)
                            : grovePaper.withValues(alpha: 0.44),
                        const Color(0x883b4a33),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: recommended
                            ? const Color(0x88ffe190)
                            : const Color(0x660b1d12),
                        blurRadius: recommended ? 18 : 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(49),
                          bottom: Radius.circular(15),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              groveStationBgAsset(record),
                              cacheWidth: 260,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) =>
                                  const ColoredBox(color: Color(0xff2c5c3e)),
                            ),
                            if (explored)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
                                child: Image.asset(
                                  record.assetPath,
                                  cacheWidth: 200,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.park_outlined,
                                    color: grovePaper,
                                  ),
                                ),
                              )
                            else
                              Center(
                                child: Padding(
                                  padding: EdgeInsets.all(
                                    record.mechanic ==
                                                StationMechanic.foliageCanopy ||
                                            record.mechanic ==
                                                StationMechanic.woodenSlider
                                        ? 0
                                        : 12,
                                  ),
                                  child: _miniMechanismArt(),
                                ),
                              ),
                            // Soft mossy ground edge anchoring the vignette into the path
                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 16,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Color(0x90152b1b),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Tiny leaf-tag indicator tucked unobtrusively into bottom corner
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: explored
                                ? const Color(0xdc21553b)
                                : const Color(0xcc11281b),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: groveGoldBright.withValues(alpha: 0.78),
                              width: 1.0,
                            ),
                          ),
                          child: recalled
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: groveGoldBright,
                                )
                              : Text(
                                  '${record.sequence}',
                                  style: const TextStyle(
                                    color: groveGoldBright,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                // Lightweight translucent leaf-green nameplate pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xb2112a1d),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (recommended || explored)
                          ? groveGoldBright.withValues(alpha: 0.72)
                          : grovePaper.withValues(alpha: 0.28),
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
    StationMechanic.floweringBush ||
    StationMechanic.floweringBranches ||
    StationMechanic.wildflowerVerge ||
    StationMechanic.lotusWater ||
    StationMechanic.floweringArch ||
    StationMechanic.skyWindow => const SizedBox.shrink(),
    StationMechanic.copperShutters => Row(
      children: [
        Expanded(
          child: Image.asset(
            '${groveTrailAssets}shutter.webp',
            cacheWidth: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        Expanded(
          child: Image.asset(
            '${groveTrailAssets}shutter-right.webp',
            cacheWidth: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: Image.asset(
              '${groveTrailAssets}knob.webp',
              cacheWidth: 64,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    ),
    StationMechanic.foliageCanopy => Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          '${groveAssets}foliage_curtain_left.webp',
          cacheWidth: 160,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        Transform.flip(
          flipX: true,
          child: Image.asset(
            '${groveAssets}foliage_curtain_left.webp',
            cacheWidth: 160,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
                  // Interactive anatomy observation hotspot (hidden on static non-tappable assessment previews)
                  if (showSpotlight || onTap != null)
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
