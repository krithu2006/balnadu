import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/story_artwork_dimensions.dart';
import '../theme/app_theme.dart';
import 'achievement_reveal.dart';
import 'floating_page_header.dart';
import 'glass.dart';
import 'language_toggle_button.dart';
import 'story_image.dart';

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
  });

  final String title;
  final Widget child;
  final Widget? action;
  final bool showLanguage;

  @override
  Widget build(BuildContext context) {
    final expanded = MediaQuery.textScalerOf(context).scale(22) > 29;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
            child: FloatingPageHeader(
              title: title,
              titleKey: const ValueKey('quiz_journey_header_text'),
              titleStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 22,
                height: 1.16,
                fontWeight: FontWeight.w700,
              ),
              centerTitle: expanded,
              readerTitleBelowControls: expanded,
              trailing: showLanguage
                  ? const LanguageToggleButton(circular: true)
                  : null,
            ),
          ),
          Flexible(child: child),
          ?action,
        ],
      ),
    );
  }
}

/// Shared quiz palette with quiet, stage-specific ornament behind live content.
class QuizJourneyBackdrop extends StatelessWidget {
  const QuizJourneyBackdrop({
    super.key,
    required this.stage,
    required this.child,
  });

  final QuizStage stage;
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
      lotusBorder: true,
      lotusPlacement: ornament,
      lotusWeight: stage == QuizStage.review ? 1.15 : 1.55,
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
