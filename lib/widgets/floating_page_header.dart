import 'package:flutter/material.dart';
import 'glass.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

/// Balanced independent controls: no enclosing material behind the title.
class FloatingPageHeader extends StatelessWidget {
  const FloatingPageHeader({
    super.key,
    required this.title,
    this.titleStyle,
    this.showBack = true,
    this.onBack,
    this.trailing,
    this.backKey,
    this.titleKey,
    this.fitTitle = false,
    this.balanceStoryTitle = false,
    this.storyTitleMaxHeight = 64,
  });
  final String title;
  final bool fitTitle;

  /// Opt-in line balancing for localized story titles in narrow reader chrome.
  /// Other floating page headers retain their existing layout.
  final bool balanceStoryTitle;
  final double storyTitleMaxHeight;
  final TextStyle? titleStyle;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Key? backKey, titleKey;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (showBack)
        RoundGlassBackButton(
          size: 50,
          clearMaterial: true,
          onTap: onBack,
          buttonKey: backKey,
        ),
      if (!showBack) const SizedBox(width: 50),
      const SizedBox(width: 10),
      Expanded(
        child: IgnorePointer(
          child: Semantics(
            header: true,
            child: balanceStoryTitle
                ? _BalancedStoryHeaderTitle(
                    title: title,
                    titleKey: titleKey,
                    style: _titleStyle(context),
                    maxHeight: storyTitleMaxHeight,
                  )
                : fitTitle
                ? FittedBox(fit: BoxFit.scaleDown, child: _title(context))
                : _title(context),
          ),
        ),
      ),
      const SizedBox(width: 10),
      SizedBox(width: 50, height: 50, child: trailing),
    ],
  );
  Widget _title(BuildContext context) => Text(
    title,
    key: titleKey,
    textAlign: TextAlign.center,
    maxLines: fitTitle ? 1 : 2,
    overflow: TextOverflow.ellipsis,
    style: _titleStyle(context),
  );

  TextStyle _titleStyle(BuildContext context) =>
      titleStyle ??
      AppFonts.display(
        Get.locale,
        base: TextStyle(
          fontSize: 28,
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).textTheme.titleLarge?.color ?? AppColors.ink,
          shadows: [
            Shadow(
              color: Theme.of(
                context,
              ).scaffoldBackgroundColor.withValues(alpha: .7),
              blurRadius: 5,
            ),
          ],
        ),
      );
}

/// Measures the actual localized glyphs and constrains the middle title lane
/// until a long name occupies two balanced lines. It leaves the source string
/// untouched and never changes the flanking navigation/action geometry.
class _BalancedStoryHeaderTitle extends StatelessWidget {
  const _BalancedStoryHeaderTitle({
    required this.title,
    required this.titleKey,
    required this.style,
    required this.maxHeight,
  });

  final String title;
  final Key? titleKey;
  final TextStyle style;
  final double maxHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final laneWidth = constraints.maxWidth;
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);
      final baseSize = style.fontSize ?? 28;
      var chosenWidth = laneWidth;
      var chosenSize = baseSize;

      // Keep short names at their approved size and in the original lane.
      final natural = _measure(
        title,
        style,
        scaler,
        direction,
        10000,
        maxLines: 1,
      );
      final fitsNaturally =
          natural.width <= laneWidth && natural.height <= maxHeight;

      // Only the long-title path performs the bounded width search. At a
      // narrow accessibility viewport, reduce font size just enough to keep
      // two complete lines inside the existing fixed reader header clearance.
      if (!fitsNaturally) {
        for (var size = baseSize; size >= 16; size -= .5) {
          final candidateStyle = style.copyWith(fontSize: size);
          final widest = _measure(
            title,
            candidateStyle,
            scaler,
            direction,
            laneWidth,
            maxLines: 2,
          );
          if (widest.height > maxHeight + .1) continue;
          if (widest.lines.length == 1 && !widest.exceeded) {
            chosenSize = size;
            break;
          }
          double? bestScore;
          for (var width = laneWidth; width >= laneWidth * .53; width -= 2) {
            final result = _measure(
              title,
              candidateStyle,
              scaler,
              direction,
              width,
              maxLines: 2,
            );
            if (result.exceeded || result.lines.length != 2) continue;
            final a = result.lines[0].width;
            final b = result.lines[1].width;
            final longer = a > b ? a : b;
            final shorter = a < b ? a : b;
            // A complete word such as "Muni" is a sound second line even
            // when it is shorter. The ratio guard targets split words.
            if (shorter < longer * .42 && !title.contains(' ')) continue;
            final score = (a - b).abs() + (laneWidth - width) * .025;
            if (bestScore == null || score < bestScore) {
              bestScore = score;
              chosenWidth = width;
              chosenSize = size;
            }
          }
          if (bestScore != null) {
            break;
          }
        }
      }

      // Extremely large custom scaling can outrun the fixed chrome. The
      // existing ellipsis remains the final safety net, with no layout jump.
      return Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          // Font assets can resolve after the first layout. ScaleDown uses
          // the live laid-out glyphs as a final guard against taller text
          // under accessibility scaling without changing either control.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: chosenWidth,
              child: Text(
                title,
                key: titleKey,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(fontSize: chosenSize),
              ),
            ),
          ),
        ),
      );
    },
  );

  static _TitleMeasurement _measure(
    String title,
    TextStyle style,
    TextScaler scaler,
    TextDirection direction,
    double width, {
    required int maxLines,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: width);
    final lines = painter.computeLineMetrics();
    final result = _TitleMeasurement(
      width: lines.isEmpty
          ? 0
          : lines.map((line) => line.width).reduce((a, b) => a > b ? a : b),
      height: painter.height,
      exceeded: painter.didExceedMaxLines,
      lines: lines,
    );
    painter.dispose();
    return result;
  }
}

class _TitleMeasurement {
  const _TitleMeasurement({
    required this.width,
    required this.height,
    required this.exceeded,
    required this.lines,
  });

  final double width;
  final double height;
  final bool exceeded;
  final List<LineMetrics> lines;
}

/// Only the independent controls own material. Scrolling paint is clipped
/// below the chrome, leaving the actual page atmosphere visible around it.
class FloatingPageOverlay extends StatelessWidget {
  const FloatingPageOverlay({
    super.key,
    required this.header,
    required this.child,
    this.protectScrollUnder = true,
  });
  final Widget header, child;

  /// Readers and pages with an existing bounded viewport retain their own
  /// artwork/gesture geometry instead of receiving another clipping boundary.
  final bool protectScrollUnder;
  static const double bodyTopPadding = 12;
  static double contentInset(BuildContext context) =>
      28 +
      (MediaQuery.textScalerOf(context).scale(28) * 2.2).clamp(
        50,
        double.infinity,
      );
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: protectScrollUnder
            ? FloatingPageContentViewport(child: child)
            : child,
      ),
      Positioned(top: 8, left: 18, right: 18, child: header),
    ],
  );
}

/// Clips only scrolling content, never the background or header controls.
/// The actual viewport starts below the controls so focus, semantics and
/// Scrollable.ensureVisible reveal content into the usable area as well.
/// Pages use [FloatingPageOverlay.bodyTopPadding] inside this viewport.
class FloatingPageContentViewport extends StatelessWidget {
  const FloatingPageContentViewport({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top:
          FloatingPageOverlay.contentInset(context) -
          FloatingPageOverlay.bodyTopPadding,
    ),
    child: ClipRect(
      key: const ValueKey('floating_header_content_clip'),
      child: child,
    ),
  );
}

/// A viewport-fixed background wash with no surface, border or hit target.
/// Content still colors the lenses as it passes underneath the fading edge.
class FloatingHeaderReadabilityFade extends StatelessWidget {
  const FloatingHeaderReadabilityFade({super.key});

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final height = (MediaQuery.textScalerOf(context).scale(28) * 2.2 + 28)
        .clamp(90.0, 110.0);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  background.withValues(alpha: isDark ? .88 : .84),
                  background.withValues(alpha: isDark ? .92 : .88),
                  background.withValues(alpha: isDark ? .48 : .42),
                  background.withValues(alpha: 0),
                ],
                stops: const [0, .62, .82, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
