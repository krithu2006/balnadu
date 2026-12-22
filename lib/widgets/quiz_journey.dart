import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:math' as math;

import '../data/story_artwork_dimensions.dart';
import '../theme/app_theme.dart';
import 'achievement_reveal.dart';
import 'floating_page_header.dart';
import 'glass.dart';
import 'language_toggle_button.dart';
import 'story_image.dart';
import 'traditional_page_ornament.dart';

enum QuizStage {
  welcome,
  choice,
  picture,
  matching,
  ordering,
  feedback,
  result,
  review,
}

/// Holds the floating controls above the natural scrolling viewport.
class QuizJourneyFrame extends StatelessWidget {
  const QuizJourneyFrame({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.showLanguage = true,
    this.scrollUnderHeader = false,
  });

  final String title;
  final Widget child;
  final Widget? action;
  final bool showLanguage;
  final bool scrollUnderHeader;

  @override
  Widget build(BuildContext context) {
    final expanded = MediaQuery.textScalerOf(context).scale(22) > 29;
    final header = FloatingPageHeader(
      title: title,
      titleKey: const ValueKey('quiz_journey_header_text'),
      titleStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontSize: 22,
        height: 1.16,
        fontWeight: FontWeight.w700,
      ),
      centerTitle: !scrollUnderHeader && expanded,
      readerTitleBelowControls: !scrollUnderHeader && expanded,
      protectLensContent: scrollUnderHeader,
      trailing: showLanguage
          ? const LanguageToggleButton(circular: true)
          : null,
    );
    return SafeArea(
      child: Column(
        children: [
          if (scrollUnderHeader)
            Expanded(
              child: FloatingPageOverlay(
                header: header,
                collapseOnScroll: true,
                protectScrollUnder: false,
                child: child,
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
              child: header,
            ),
            Flexible(child: child),
          ],
          ?action,
        ],
      ),
    );
  }
}

class QuizUnavailablePage extends StatelessWidget {
  const QuizUnavailablePage({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FloatingPageOverlay(
      header: FloatingPageHeader(title: 'quiz_title'.tr),
      child: FloatingPageScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text('iq_unavailable'.tr)),
      ),
    ),
  );
}

/// Shared quiz palette with quiet, stage-specific ornament behind live content.
class QuizJourneyBackdrop extends StatelessWidget {
  const QuizJourneyBackdrop({
    super.key,
    required this.stage,
    required this.child,
    this.useGameArtwork = false,
  });

  final QuizStage stage;
  final bool useGameArtwork;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (alignment, ornament) = switch (stage) {
      QuizStage.welcome => (Alignment.topCenter, LotusPlacement.notifications),
      QuizStage.choice => (Alignment.centerRight, LotusPlacement.search),
      QuizStage.picture => (Alignment.topRight, LotusPlacement.detail),
      QuizStage.matching => (Alignment.centerLeft, LotusPlacement.family),
      QuizStage.ordering => (Alignment.bottomRight, LotusPlacement.settings),
      QuizStage.feedback => (Alignment.bottomCenter, LotusPlacement.home),
      QuizStage.result => (Alignment.center, LotusPlacement.profile),
      QuizStage.review => (Alignment.bottomLeft, LotusPlacement.about),
    };
    return GlassPageAtmosphere(
      lotusBorder: useGameArtwork,
      lotusPlacement: ornament,
      lotusWeight: stage == QuizStage.review ? 1.15 : 1.55,
      ornament: useGameArtwork
          ? null
          : TraditionalPageOrnament(
              stage == QuizStage.result
                  ? TraditionalOrnament.milestone
                  : TraditionalOrnament.quiz,
            ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: alignment,
            radius: .94,
            colors: [
              colors.tertiary.withValues(alpha: .19),
              colors.primary.withValues(alpha: .065),
              Colors.transparent,
            ],
            stops: const [0, .58, 1],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Uses the whole artwork and reserves its native geometry before decoding.
class QuizArtwork extends StatelessWidget {
  const QuizArtwork({
    super.key,
    required this.path,
    required this.maxHeight,
    this.radius = 12,
  });

  final String path;
  final double maxHeight;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ratio = storyArtworkAspectRatio(path) ?? 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, maxHeight * ratio);
        return Center(
          child: SizedBox(
            width: width,
            height: width / ratio,
            child: StoryImage(
              imagePath: path,
              borderRadius: BorderRadius.circular(radius),
              fit: BoxFit.contain,
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, 1400),
            ),
          ),
        );
      },
    );
  }
}

/// The only moving part of the progress strip is the current petal.
class QuizJourneyProgress extends StatelessWidget {
  const QuizJourneyProgress({
    super.key,
    required this.current,
    required this.total,
    required this.completed,
  });

  final int current, total, completed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final position = 'iq_progress'.trParams({
      'current': '$current',
      'total': '$total',
    });
    return Semantics(
      label: position,
      value: 'iq_journey_completed'.trParams({'count': '$completed'}),
      child: ExcludeSemantics(
        child: GlassSurface(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
          borderRadius: BorderRadius.circular(16),
          fill: colors.surface.withValues(alpha: .62),
          boxShadow: const [],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 22,
                child: Row(
                  children: [
                    for (var index = 0; index < total; index++)
                      Expanded(
                        child: Center(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: index < completed ? 1 : 0),
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 260),
                            builder: (context, value, child) => CustomPaint(
                              size: const Size(23, 19),
                              painter: _JourneyLotus(
                                Color.lerp(
                                  colors.outlineVariant,
                                  AppColors.saffronText,
                                  value,
                                )!,
                                outlined:
                                    index == current - 1 && index >= completed,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                position,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QuizLotusMedallion extends StatelessWidget {
  const QuizLotusMedallion({
    super.key,
    required this.size,
    this.animate = true,
  });

  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final medallion = ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              colors.primary.withValues(alpha: .3),
              colors.primary.withValues(alpha: .08),
            ],
          ),
          border: Border.all(color: colors.primary.withValues(alpha: .28)),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: CustomPaint(
              size: Size(size * .62, size * .54),
              painter: _JourneyLotus(AppColors.saffronText),
            ),
          ),
        ),
      ),
    );
    return animate
        ? AchievementReveal(
            duration: const Duration(milliseconds: 420),
            child: medallion,
          )
        : medallion;
  }
}

/// A one-shot participation celebration. It does not represent an earned badge.
class QuizCelebration extends StatelessWidget {
  const QuizCelebration({super.key, required this.perfect});
  final bool perfect;

  @override
  Widget build(BuildContext context) {
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        height: 190,
        child: CustomPaint(
          painter: _CelebrationPainter(value, perfect),
          child: Center(
            child: Transform.scale(
              scale:
                  .68 + .32 * Curves.easeOutBack.transform(value.clamp(0, 1)),
              child: Opacity(
                opacity: value.clamp(0, 1),
                child: ExcludeSemantics(
                  child: CustomPaint(
                    size: const Size.square(138),
                    painter: _CelebrationLotus(value),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CelebrationLotus extends CustomPainter {
  const _CelebrationLotus(this.bloom);
  final double bloom;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffffe49a), Color(0xffb77c1c), Color(0xfff7d479)],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      radius * .86,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          radius: 1.1,
          colors: [Color(0xfffff4c9), Color(0xffedc45e), Color(0xffbd8123)],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      radius * .85,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xffa66f1e),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy + radius * .30);
    canvas.scale(radius / 60, radius / 60);
    final opening = .45 + .55 * bloom;
    void petal(
      double angle,
      double width,
      double height,
      Color light,
      Color dark,
    ) {
      canvas.save();
      canvas.rotate(angle * opening);
      final shape = Path()
        ..moveTo(0, 0)
        ..cubicTo(-width, -height * .22, -width, -height * .72, 0, -height)
        ..cubicTo(width, -height * .72, width, -height * .22, 0, 0)
        ..close();
      canvas.drawPath(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, dark],
          ).createShader(Rect.fromLTWH(-width, -height, width * 2, height)),
      );
      canvas.drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7
          ..color = const Color(0xffa86c18),
      );
      canvas.restore();
    }

    petal(-.93, 17, 39, const Color(0xffffdc79), const Color(0xffbd8020));
    petal(.93, 17, 39, const Color(0xffffdc79), const Color(0xffbd8020));
    petal(-.48, 15, 49, const Color(0xffffe898), const Color(0xffc38b2b));
    petal(.48, 15, 49, const Color(0xffffe898), const Color(0xffc38b2b));
    petal(0, 14, 54, const Color(0xffffefb1), const Color(0xffc68f30));
    canvas.drawArc(
      const Rect.fromLTWH(-38, -14, 76, 25),
      0,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xffa46a19),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CelebrationLotus oldDelegate) =>
      oldDelegate.bloom != bloom;
}

class _CelebrationPainter extends CustomPainter {
  const _CelebrationPainter(this.progress, this.perfect);
  final double progress;
  final bool perfect;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xffffc64c).withValues(alpha: .27 * progress),
          const Color(0xffffd977).withValues(alpha: .11 * progress),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 95));
    canvas.drawCircle(center, 95, glow);
    final ring = Paint()
      ..color = const Color(0xffc49432).withValues(alpha: .65 * progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 75, ring);
    canvas.drawCircle(
      center,
      80,
      ring..color = ring.color.withValues(alpha: .25 * progress),
    );
    final petals = perfect ? 12 : 8;
    for (var i = 0; i < petals; i++) {
      final angle = i * math.pi * 2 / petals - math.pi / 2;
      final distance = 82 + 9 * progress;
      final position =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(angle + math.pi / 2);
      canvas.drawPath(
        Path()
          ..moveTo(0, -7)
          ..quadraticBezierTo(5, 0, 0, 7)
          ..quadraticBezierTo(-5, 0, 0, -7),
        Paint()
          ..color = const Color(0xffd9a844).withValues(alpha: .6 * progress),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.perfect != perfect;
}

class _JourneyLotus extends CustomPainter {
  const _JourneyLotus(this.color, {this.outlined = false});
  final Color color;
  final bool outlined;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 20);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..style = outlined ? PaintingStyle.stroke : PaintingStyle.fill;
    canvas.drawPath(
      Path()
        ..moveTo(12, 17)
        ..cubicTo(7, 15, 7, 8, 12, 2)
        ..cubicTo(17, 8, 17, 15, 12, 17)
        ..close(),
      paint,
    );
    paint.color = color.withValues(alpha: color.a * .75);
    final leaf = Path()
      ..moveTo(11, 18)
      ..cubicTo(4, 18, 1, 15, 1, 8)
      ..cubicTo(6, 9, 8, 12, 11, 18)
      ..close();
    canvas.drawPath(leaf, paint);
    canvas.translate(24, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(leaf, paint);
  }

  @override
  bool shouldRepaint(_JourneyLotus oldDelegate) =>
      color != oldDelegate.color || outlined != oldDelegate.outlined;
}

Widget quizTitle(BuildContext context, String text) => Semantics(
  header: true,
  child: Text(
    text,
    style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.22),
  ),
);
