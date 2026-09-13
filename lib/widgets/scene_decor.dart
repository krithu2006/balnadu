import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/story_page.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';

/// Which little ornament introduces a scene. Deliberately a small closed set
/// — a child should start recognising them, which only happens if the same
/// few keep coming back.
enum SceneMotifKind { lotus, leaf, flame, spark, star }

/// The visual identity of one scene: the accent that washes the page and the
/// card behind it, plus the ornament that sits above the prose.
///
/// Mood is authored per page in the story data (see `_bahubaliMoods` and
/// friends), so this is the single place that decides what a mood *looks*
/// like. Both [_ReaderAtmosphere] and the reading card resolve through here,
/// which is what keeps the background and the page agreeing with each other.
class SceneTheme {
  final Color accent;
  final SceneMotifKind motif;

  const SceneTheme({required this.accent, required this.motif});

  /// The deep teal used for contemplative scenes. It is not a palette role —
  /// it is the reader's own "quiet" accent, and predates this file as the
  /// background tint for stillness.
  static const Color calmTeal = Color(0xFF0F5C5E);

  static SceneTheme of(SceneMood mood) => switch (mood) {
    SceneMood.majestic => SceneTheme(
      accent: AppColors.goldDeep,
      motif: SceneMotifKind.lotus,
    ),
    SceneMood.stillness => const SceneTheme(
      accent: calmTeal,
      motif: SceneMotifKind.lotus,
    ),
    SceneMood.playful => SceneTheme(
      accent: AppColors.softGreenDeep,
      motif: SceneMotifKind.leaf,
    ),
    SceneMood.tense => SceneTheme(
      accent: AppColors.clay,
      motif: SceneMotifKind.flame,
    ),
    SceneMood.epiphany => SceneTheme(
      accent: AppColors.violet,
      motif: SceneMotifKind.spark,
    ),
    SceneMood.joyful => SceneTheme(
      accent: AppColors.brightOrange,
      motif: SceneMotifKind.star,
    ),
  };
}

/// The scene ornament above the prose, flanked by the reader's gold hairlines.
///
/// It pops in with a small elastic bounce whenever the scene changes under
/// it, so turning the page has a visible reward. The motion is deliberately
/// one-shot rather than a permanent loop: a forever-animating widget keeps
/// the whole screen from ever reaching a settled frame (it would hang every
/// `pumpAndSettle` in the suite) and costs a repaint every frame of a screen
/// a child may sit on for minutes. Tying the motion to the page turn puts it
/// exactly where it is being looked at.
class SceneMotif extends StatefulWidget {
  final SceneMotifKind kind;
  final Color accent;

  const SceneMotif({super.key, required this.kind, required this.accent});

  @override
  State<SceneMotif> createState() => _SceneMotifState();
}

class _SceneMotifState extends State<SceneMotif>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  )..forward();

  @override
  void didUpdateWidget(covariant SceneMotif oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.kind != oldWidget.kind) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  Widget _icon() {
    // The lotus is the app's own motif and has a painter already; the rest
    // are rounded Material glyphs picked to read at ~20dp.
    if (widget.kind == SceneMotifKind.lotus) {
      return LotusIcon(size: 20, color: widget.accent);
    }
    return Icon(
      switch (widget.kind) {
        SceneMotifKind.leaf => Icons.eco_rounded,
        SceneMotifKind.flame => Icons.local_fire_department_rounded,
        SceneMotifKind.spark => Icons.auto_awesome_rounded,
        SceneMotifKind.star => Icons.star_rounded,
        SceneMotifKind.lotus => Icons.spa_rounded, // unreachable; kept total
      },
      size: 21,
      color: widget.accent,
    );
  }

  Widget _rule({required bool reversed}) {
    final gold = AppColors.gold.withValues(alpha: .5);
    return Container(
      width: 40,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: reversed
              ? [gold, Colors.transparent]
              : [Colors.transparent, gold],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _rule(reversed: false),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ScaleTransition(
            scale: Tween<double>(begin: .55, end: 1).animate(
              CurvedAnimation(parent: _pop, curve: Curves.elasticOut),
            ),
            child: RotationTransition(
              turns: Tween<double>(begin: -.08, end: 0).animate(
                CurvedAnimation(parent: _pop, curve: Curves.easeOutBack),
              ),
              child: SizedBox.square(
                dimension: 22,
                child: Center(child: _icon()),
              ),
            ),
          ),
        ),
        _rule(reversed: true),
      ],
    );
  }
}

/// Soft illustration-style shapes behind the reading surface: a few blurred
/// blobs in the scene's accent and a scalloped arc along the top edge, so the
/// card reads as a storybook page rather than a document viewer.
///
/// Kept faint on purpose — it is texture under the prose, and the body text
/// still has to clear contrast on it. The blob positions come from the same
/// deterministic noise the rest of [decorations.dart] uses, so nothing
/// shimmers between repaints.
class StoryCardDecorPainter extends CustomPainter {
  final Color accent;
  final bool isDark;

  const StoryCardDecorPainter({required this.accent, required this.isDark});

  /// Matches `_noise` in decorations.dart: stable pseudo-random in [0,1).
  static double _noise(int seed) =>
      (math.sin(seed * 12.9898) * 43758.5453).abs() % 1;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Three soft washes — upper-left, lower-right, and a small one drifting
    // near the bottom-left — give the page corners some colour without ever
    // sitting squarely behind a line of text.
    const anchors = [Offset(.12, .10), Offset(.92, .82), Offset(.18, .93)];
    for (var i = 0; i < anchors.length; i++) {
      final center = Offset(
        anchors[i].dx * size.width,
        anchors[i].dy * size.height,
      );
      final radius = (0.30 + _noise(i * 5 + 3) * 0.16) * size.shortestSide;
      paint.shader = RadialGradient(
        colors: [
          accent.withValues(alpha: isDark ? .16 : .11),
          accent.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
    paint.shader = null;

    // A scalloped ribbon just inside the top edge — the storybook border.
    final scallop = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = accent.withValues(alpha: isDark ? .22 : .18);
    const r = 9.0;
    final y = r + 6;
    for (var x = r + 10; x < size.width - r - 10; x += r * 2) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(x, y), radius: r),
        math.pi, // from the left of the circle…
        math.pi, // …over the top, giving a row of bumps
        false,
        scallop,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StoryCardDecorPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.isDark != isDark;
}
