import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass.dart';
import '../../../widgets/spring_press_feedback.dart';
import 'grove_content.dart';

const groveInk = Color(0xff142c21);
const groveMoss = Color(0xff234535);
const grovePaper = Color(0xfffff2d6);
const groveParchment = Color(0xfffaf0d9);
const groveGold = Color(0xfff0c072);
const groveGoldBright = Color(0xffffdfa0);
const groveCopper = Color(0xffa56433);
const groveBark = Color(0xff4c2d1d);
const trailAssets = 'assets/adventure/butterfly_trail/';

/// Quantized background image provider to share decode entries across screens
/// and keep GPU bitmap memory bounded.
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
    AssetImage('$trailAssets$file.webp'),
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
  double size = 28,
  Color color = groveGoldBright,
  TextAlign align = TextAlign.center,
  int maxLines = 2,
}) {
  final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
  final base = TextStyle(
    color: color,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1.14,
    shadows: color == groveGoldBright || color == grovePaper
        ? const [Shadow(color: Color(0xc0091810), blurRadius: 10, offset: Offset(0, 2))]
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
    this.soundMuted = true,
    this.soundLabel,
    this.onToggleSound,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;
  final String albumLabel;
  final VoidCallback onAlbum;
  final int progressDone;
  final int progressTotal;
  final bool showProgress;
  final bool soundMuted;
  final String? soundLabel;
  final VoidCallback? onToggleSound;

  @override
  Widget build(BuildContext context) {
    final glassFill = const Color(0x6e193427);
    final rim = Border.all(color: groveGold.withValues(alpha: 0.42), width: 1);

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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < progressDone
                                    ? groveGoldBright
                                    : grovePaper.withValues(alpha: 0.30),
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
        const SizedBox(width: 8),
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
        if (onToggleSound != null) ...[
          const SizedBox(width: 6),
          SpringPressFeedback(
            child: GlassSurface.chrome(
              borderRadius: BorderRadius.circular(24),
              fill: glassFill,
              border: rim,
              boxShadow: const [],
              child: Semantics(
                label: soundLabel ?? 'Sound',
                button: true,
                child: InkWell(
                  key: const ValueKey('grove-header-sound'),
                  borderRadius: BorderRadius.circular(24),
                  onTap: onToggleSound,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      soundMuted
                          ? Icons.volume_off_outlined
                          : Icons.volume_up_outlined,
                      color: grovePaper,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Natural carved-gold or forest-ink button with >=48dp hit target and spring
/// press feedback.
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
    final bg = primary
        ? (enabled ? const Color(0xffebbd70) : const Color(0x88b8a47b))
        : (enabled ? const Color(0xd21f3a2c) : const Color(0x661f3a2c));
    final border = primary
        ? (enabled ? const Color(0xffffe4a8) : const Color(0x44ffe4a8))
        : groveGold.withValues(alpha: enabled ? 0.52 : 0.22);
    final radius = BorderRadius.circular(primary ? 16 : 22);

    final button = Material(
      color: bg,
      borderRadius: radius,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        splashColor: groveGoldBright.withValues(alpha: 0.24),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 20,
            vertical: compact ? 8 : 11,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: border, width: primary ? 1.4 : 1.0),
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return enabled ? SpringPressFeedback(child: button) : button;
  }
}

/// Subtle, RepaintBoundary-isolated golden pollen motes & sunlight shimmer.
class AmbientPollenLayer extends StatelessWidget {
  const AmbientPollenLayer({
    super.key,
    required this.animation,
    required this.enabled,
  });

  final Animation<double> animation;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, _) => CustomPaint(
            painter: _PollenPainter(animation.value),
          ),
        ),
      ),
    );
  }
}

class _PollenPainter extends CustomPainter {
  const _PollenPainter(this.t);
  final double t;

  static const _seeds = <(double, double, double, double)>[
    (0.14, 0.22, 2.2, 0.3),
    (0.32, 0.38, 1.8, 1.2),
    (0.56, 0.18, 2.6, 2.1),
    (0.74, 0.31, 1.9, 3.0),
    (0.86, 0.48, 2.3, 4.2),
    (0.24, 0.62, 1.7, 5.1),
    (0.64, 0.58, 2.1, 0.9),
    (0.44, 0.72, 1.5, 3.7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final (bx, by, r, phase) in _seeds) {
      final angle = t * math.pi * 2 + phase;
      final x = size.width * bx + math.sin(angle) * 14;
      final y = size.height * by + math.cos(angle * 0.85) * 11;
      final alpha = 0.16 + 0.22 * (0.5 + 0.5 * math.sin(angle * 1.4));
      paint.color = groveGoldBright.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PollenPainter old) => old.t != t;
}

/// Framed natural-history study display for one ordinary animal illustration.
/// Supports optional "Look closer" spotlight ring without distorting anatomy.
class AnimalStudyFrame extends StatelessWidget {
  const AnimalStudyFrame({
    super.key,
    required this.record,
    required this.languageCode,
    this.showSpotlight = false,
    this.onTap,
    this.maxHeight = 250,
    this.showLabelBadge = false,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool showSpotlight;
  final VoidCallback? onTap;
  final double maxHeight;
  final bool showLabelBadge;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = (math.max(240.0, maxHeight * record.aspectRatio) * dpr)
        .round()
        .clamp(320, 960);
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);

    final frame = Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          colors: [Color(0xfffff9e9), Color(0xfff1e2be)],
          radius: 0.92,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: groveGold.withValues(alpha: 0.85), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x660b1d14),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.loose,
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: AspectRatio(
              aspectRatio: record.aspectRatio,
              child: LayoutBuilder(
                builder: (context, bounds) => Stack(
                  fit: StackFit.expand,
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
                              size: 40,
                              color: groveBark,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              groveText(record.lanchhana, languageCode),
                              style: const TextStyle(
                                color: groveBark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showSpotlight)
                      Positioned(
                        left: (record.spotlight.dx * bounds.maxWidth - 26)
                            .clamp(0.0, math.max(0.0, bounds.maxWidth - 52)),
                        top: (record.spotlight.dy * bounds.maxHeight - 26)
                            .clamp(0.0, math.max(0.0, bounds.maxHeight - 52)),
                        child: IgnorePointer(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.82, end: 1.0),
                            duration: reduce
                                ? Duration.zero
                                : const Duration(milliseconds: 300),
                            curve: Curves.easeOutBack,
                            builder: (_, s, child) => Transform.scale(
                              scale: s,
                              child: child,
                            ),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xffc97822),
                                  width: 3,
                                ),
                                color: const Color(0x28ffcf6e),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (showSpotlight)
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: groveGold.withValues(alpha: 0.7)),
                ),
                child: Text(
                  groveText(record.featureLabel, languageCode),
                  style: const TextStyle(
                    color: groveGoldBright,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          else if (showLabelBadge)
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.84),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${record.sequence}',
                  style: const TextStyle(
                    color: groveGoldBright,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return frame;
    return Semantics(
      button: true,
      label: groveText(record.featureHint, languageCode),
      child: GestureDetector(onTap: onTap, child: frame),
    );
  }
}

/// Interactive physical discovery stage for each of the four stations.
/// Reuses authentic shutter, latch, wooden slider, and copper screen artwork,
/// plus a curved foliage canopy reveal for station 4.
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
    duration: const Duration(milliseconds: 520),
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

  Future<void> _triggerReveal() async {
    if (_animating || widget.revealed) return;
    if (widget.reducedMotion || MediaQuery.disableAnimationsOf(context)) {
      _open.value = 1.0;
      widget.onRevealed();
      return;
    }
    _animating = true;
    try {
      await _open
          .animateTo(1.0, curve: Curves.easeOutCubic)
          .orCancel;
      if (mounted) widget.onRevealed();
    } on TickerCanceled {
      // Interrupted safely.
    } finally {
      _animating = false;
    }
  }

  void _dragSlider(double deltaFraction) {
    if (widget.revealed || _animating) return;
    if (widget.reducedMotion || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _open.value = (_open.value + deltaFraction).clamp(0.0, 1.0);
  }

  void _releaseSlider() {
    if (widget.revealed || _animating) return;
    if (_open.value >= 0.38) {
      _triggerReveal();
    } else {
      _open.animateBack(0, duration: const Duration(milliseconds: 180));
    }
  }

  @override
  Widget build(BuildContext context) {
    final prompt = groveText(widget.record.mechanicPrompt, widget.languageCode);
    final hint = groveText(widget.record.mechanicHint, widget.languageCode);
    final mechanic = widget.record.mechanic;

    return Semantics(
      label: prompt,
      hint: hint,
      button: true,
      onTap: _triggerReveal,
      child: GestureDetector(
        key: ValueKey('station-mechanic-${widget.record.id}'),
        onTap: _triggerReveal,
        onHorizontalDragUpdate: mechanic == StationMechanic.woodenSlider
            ? (d) => _dragSlider(d.delta.dx / 210)
            : null,
        onHorizontalDragEnd: mechanic == StationMechanic.woodenSlider
            ? (_) => _releaseSlider()
            : null,
        onHorizontalDragCancel: mechanic == StationMechanic.woodenSlider
            ? () {
                if (!widget.revealed && !_animating) _open.animateBack(0);
              }
            : null,
        child: AspectRatio(
          aspectRatio: 1.18,
          child: Container(
            decoration: BoxDecoration(
              gradient: const RadialGradient(
                colors: [Color(0xfffff8e5), Color(0xffe9d6ac)],
                radius: 0.9,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: groveGold.withValues(alpha: 0.90),
                width: 2.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x750b1d14),
                  blurRadius: 22,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: AnimatedBuilder(
              animation: _open,
              builder: (context, child) {
                final t = _open.value;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Underlying high-res ordinary animal illustration (bounded decode)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Opacity(
                        opacity: ((t - 0.08) / 0.65).clamp(0.0, 1.0),
                        child: Image.asset(
                          widget.record.assetPath,
                          cacheWidth: (360 * MediaQuery.devicePixelRatioOf(context))
                              .round()
                              .clamp(384, 960),
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.park_outlined,
                            size: 64,
                            color: groveBark,
                          ),
                        ),
                      ),
                    ),
                    // Mechanic-specific physical door/curtain layer
                    ...switch (mechanic) {
                      StationMechanic.copperShutters => _shutters(t),
                      StationMechanic.woodenSlider => _slider(t),
                      StationMechanic.copperScreen => _screen(t),
                      StationMechanic.foliageCanopy => _canopy(t),
                    },
                    // Subtle interactive affordance pill before opening
                    if (t < 0.25)
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 14,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: groveInk.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: groveGold.withValues(alpha: 0.78),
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
                                      fontSize: 13,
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
    );
  }

  List<Widget> _shutters(double t) {
    final swing = ((t - 0.12) / 0.88).clamp(0.0, 1.0);
    final turn = (t / 0.20).clamp(0.0, 1.0);
    return [
      Positioned.fill(
        child: Row(
          children: [
            Expanded(
              child: Transform(
                alignment: Alignment.centerLeft,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.002)
                  ..rotateY(-swing * 1.48),
                child: Image.asset(
                  '${trailAssets}shutter.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            Expanded(
              child: Transform(
                alignment: Alignment.centerRight,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.002)
                  ..rotateY(swing * 1.48),
                child: Image.asset(
                  '${trailAssets}shutter-right.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ],
        ),
      ),
      if (swing < 0.7)
        Center(
          child: Opacity(
            opacity: (1 - swing * 1.4).clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: -0.35 * turn,
              child: SizedBox(
                width: 68,
                height: 44,
                child: Image.asset(
                  '${trailAssets}latch.webp',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _slider(double t) {
    return [
      Positioned.fill(
        child: ClipRect(
          child: FractionalTranslation(
            translation: Offset(t * 1.02, 0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff5b3720), Color(0xff7d4e2d), Color(0xff4a2b18)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border(
                  left: BorderSide(color: groveGold.withValues(alpha: 0.9), width: 3),
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.double_arrow_rounded,
                  color: groveGoldBright.withValues(alpha: 0.65),
                  size: 40,
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 18,
        right: 18,
        bottom: 58,
        child: LayoutBuilder(
          builder: (_, bounds) {
            final x = (bounds.maxWidth - 48) * t;
            return SizedBox(
              height: 48,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xcc331b0e),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: groveGold.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Image.asset(
                        '${trailAssets}knob.webp',
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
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

  List<Widget> _screen(double t) {
    return [
      Positioned.fill(
        child: Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0018)
            ..rotateY(-t * 1.50),
          child: Image.asset(
            '${trailAssets}screen.webp',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
    ];
  }

  List<Widget> _canopy(double t) {
    return [
      Positioned.fill(
        child: Row(
          children: [
            Expanded(
              child: FractionalTranslation(
                translation: Offset(-t * 1.05, -t * 0.08),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xff1b3f2b), Color(0xff2e6340), Color(0xff193926)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: Icon(Icons.eco_rounded, color: groveGoldBright, size: 42),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: FractionalTranslation(
                translation: Offset(t * 1.05, -t * 0.08),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xff193926), Color(0xff2e6340), Color(0xff1b3f2b)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Icon(Icons.eco_rounded, color: groveGoldBright, size: 42),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

/// Animated friendly butterfly guide that flies smoothly between normalized
/// forest coordinates.
class ButterflyGuide extends StatelessWidget {
  const ButterflyGuide({
    super.key,
    required this.anchor,
    required this.flutter,
    required this.reducedMotion,
    this.size = 56,
  });

  final Offset anchor;
  final Animation<double> flutter;
  final bool reducedMotion;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedAlign(
      alignment: Alignment(anchor.dx * 2 - 1, anchor.dy * 2 - 1),
      duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 680),
      curve: Curves.easeInOutCubic,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: flutter,
            builder: (_, child) {
              final phase = reducedMotion ? 0.0 : flutter.value * math.pi * 2;
              final bobY = math.sin(phase) * 7.0;
              final tilt = math.sin(phase * 0.5) * 0.14;
              final wing = 1.0 - 0.22 * math.pow(math.sin(phase * 4.5), 2);
              return Transform.translate(
                offset: Offset(0, bobY),
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(scaleX: wing, child: child),
                ),
              );
            },
            child: SizedBox(
              width: size,
              height: size,
              child: Image.asset(
                '${trailAssets}butterfly.webp',
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
