import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' show lerpDouble;
import 'glass.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

/// Independent navigation lenses: compact leading titles on inner pages;
/// readers keep their balanced title lane and original control geometry.
class FloatingPageHeader extends StatelessWidget {
  const FloatingPageHeader({
    super.key,
    required this.title,
    this.titleStyle,
    this.showBack = true,
    this.onBack,
    this.trailing,
    this.trailingWidth = 50,
    this.backKey,
    this.titleKey,
    this.fitTitle = false,
    this.balanceStoryTitle = false,
    this.preferSingleLine = false,
    this.storyTitleMaxHeight = 64,
    this.readerTitleBelowControls = false,
    this.centerTitle,
    this.scrollProgress,
    this.protectLensContent = false,
    this.translucentOnScroll = false,
  });
  final String title;
  final bool? centerTitle;
  final bool fitTitle;

  /// Opt-in line balancing for localized story titles in narrow reader chrome.
  /// Other floating page headers use the compact leading composition.
  final bool balanceStoryTitle;
  final bool preferSingleLine;
  final double storyTitleMaxHeight;

  /// Gives a reader heading its own lane at narrow accessibility widths.
  final bool readerTitleBelowControls;
  final TextStyle? titleStyle;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? trailing;
  final double trailingWidth;
  final Key? backKey, titleKey;
  final ValueListenable<double>? scrollProgress;

  /// Keeps scroll-under lenses readable and fits wide titles in their lane.
  final bool protectLensContent;
  final bool translucentOnScroll;

  FloatingPageHeader withScrollProgress(ValueListenable<double> progress) =>
      FloatingPageHeader(
        key: key,
        title: title,
        titleStyle: titleStyle,
        showBack: showBack,
        onBack: onBack,
        trailing: trailing,
        trailingWidth: trailingWidth,
        backKey: backKey,
        titleKey: titleKey,
        fitTitle: fitTitle,
        balanceStoryTitle: balanceStoryTitle,
        preferSingleLine: preferSingleLine,
        storyTitleMaxHeight: storyTitleMaxHeight,
        readerTitleBelowControls: readerTitleBelowControls,
        centerTitle: centerTitle,
        scrollProgress: progress,
        protectLensContent: protectLensContent,
        translucentOnScroll: translucentOnScroll,
      );

  @override
  Widget build(BuildContext context) {
    // Reader metrics and title balancing stay unchanged. Inner pages use the
    // compact leading composition; it never reserves an empty trailing lane.
    final centered = centerTitle ?? balanceStoryTitle;
    final collapseSignal =
        scrollProgress ?? _FloatingHeaderLayout.maybeOf(context)?.progress;
    if (collapseSignal != null && !centered) {
      return _buildCollapsingHeader(context, collapseSignal);
    }
    if (!centered) {
      return Row(
        children: [
          if (showBack) ...[
            RoundGlassBackButton(
              size: 48,
              liquidMaterial: true,
              onTap: onBack,
              buttonKey: backKey,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: IgnorePointer(
                child: Semantics(
                  header: true,
                  child: LiquidNavigationGlass(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    child: balanceStoryTitle && fitTitle
                        ? _BalancedStoryHeaderTitle(
                            title: title,
                            titleKey: titleKey,
                            style: (titleStyle ?? _titleStyle(context))
                                .copyWith(
                                  fontSize: 22,
                                  height: 1.15,
                                  fontWeight: FontWeight.w600,
                                  shadows:
                                      LiquidNavigationGlass.foregroundShadows(
                                        context,
                                      ),
                                ),
                            maxHeight: storyTitleMaxHeight - 16,
                            fitTitle: true,
                            preferSingleLine: preferSingleLine,
                          )
                        : Text(
                            title,
                            key: titleKey,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (titleStyle ?? _titleStyle(context))
                                .copyWith(
                                  fontSize: 22,
                                  height: 1.15,
                                  fontWeight: FontWeight.w600,
                                  shadows:
                                      LiquidNavigationGlass.foregroundShadows(
                                        context,
                                      ),
                                ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            SizedBox(width: trailingWidth, height: 50, child: trailing),
          ],
        ],
      );
    }
    final readerBack = showBack
        ? RoundGlassBackButton(
            size: 50,
            clearMaterial: true,
            liquidMaterial: true,
            onTap: onBack,
            buttonKey: backKey,
          )
        : const SizedBox(width: 50);
    final readerTrailing = SizedBox(
      width: trailingWidth,
      height: 50,
      child: trailing,
    );
    if (readerTitleBelowControls) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [readerBack, const Spacer(), readerTrailing]),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: Semantics(
              header: true,
              child: Text(
                title,
                key: titleKey,
                textAlign: TextAlign.center,
                style: _titleStyle(context),
              ),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        readerBack,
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
                      fitTitle: fitTitle,
                      preferSingleLine: preferSingleLine,
                    )
                  : fitTitle
                  ? FittedBox(fit: BoxFit.scaleDown, child: _title(context))
                  : _title(context),
            ),
          ),
        ),
        const SizedBox(width: 10),
        readerTrailing,
      ],
    );
  }

  Widget _buildCollapsingHeader(
    BuildContext context,
    ValueListenable<double> progressListenable,
  ) => ValueListenableBuilder<double>(
    valueListenable: progressListenable,
    builder: (context, progressValue, _) {
      final reducedMotion =
          MediaQuery.disableAnimationsOf(context) ||
          (protectLensContent && MediaQuery.accessibleNavigationOf(context));
      final scroll = progressValue.clamp(0.0, 1.0);
      final progress = reducedMotion ? 0.0 : scroll;
      // Reach full coverage in the first 26 dp, before the body reaches the
      // foreground. This follows scroll even when title geometry stays still.
      final backingOpacity = (scroll * 4).clamp(0.0, 1.0);
      final backing = protectLensContent && !translucentOnScroll
          ? Theme.of(
              context,
            ).colorScheme.surface.withValues(alpha: backingOpacity)
          : null;
      final textScaler = MediaQuery.textScalerOf(context);
      const expandedFontSize = 32.0;
      const collapsedFontSize = 22.0;
      final expandedTitleHeight = (textScaler.scale(expandedFontSize) * 1.1 + 8)
          .clamp(48.0, 180.0);
      final collapsedTitleHeight =
          (textScaler.scale(collapsedFontSize) * 1.1 + 16).clamp(50.0, 120.0);
      final expandedTitleTop = FloatingPageOverlay.expandedTitleTop(context);
      final expandedHeaderHeight = FloatingPageOverlay.expandedHeaderHeight(
        context,
      );
      final collapsedHeaderHeight = FloatingPageOverlay.collapsedHeaderHeight(
        context,
      );
      final headerHeight = lerpDouble(
        expandedHeaderHeight,
        collapsedHeaderHeight,
        progress,
      )!;
      // Clear the fixed controls horizontally before moving into their row.
      // This small initial vertical hold keeps long scaled text collision-free
      // while every value still follows the live scroll position directly.
      final verticalProgress = ((progress - .2) / .8).clamp(0.0, 1.0);
      final titleTop = lerpDouble(expandedTitleTop, 0, verticalProgress)!;
      final titleAreaHeight = lerpDouble(
        expandedTitleHeight,
        collapsedTitleHeight,
        progress,
      )!;
      final style = (titleStyle ?? _titleStyle(context)).copyWith(
        fontSize: lerpDouble(expandedFontSize, collapsedFontSize, progress),
        height: 1.1,
        fontWeight: FontWeight.lerp(FontWeight.w700, FontWeight.w600, progress),
        shadows: LiquidNavigationGlass.foregroundShadows(context),
      );
      final titleText = Text(
        title,
        key: titleKey,
        textAlign: TextAlign.start,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
      return SizedBox(
        height: headerHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            // The root title's lens can extend past the text margin, so its
            // curved clip never trims a leading glyph while text lands at18dp.
            final collapsedLeft = showBack ? 58.0 : -13.0;
            final collapsedRight = trailing == null ? 0.0 : trailingWidth + 10;
            final expandedLeft = 0.0;
            final expandedRight = 0.0;
            // Establish the trailing-control lane early in the transition so
            // long localized titles never pass underneath the action.
            // The same applies to the Back button when the expanded title
            // passes its center; both lanes clear before the text moves into
            // the compact leading position.
            final laneProgress = (progress * 5).clamp(0.0, 1.0);
            final left = lerpDouble(
              expandedLeft,
              collapsedLeft,
              showBack ? laneProgress : progress,
            )!;
            final right = lerpDouble(
              expandedRight,
              collapsedRight,
              laneProgress,
            )!;
            final safeRight = right.clamp(0.0, width);
            final safeLeft = left.clamp(
              showBack ? 0.0 : -13.0,
              width - safeRight,
            );
            final alignment = Alignment.lerp(
              Alignment.center,
              Alignment.centerLeft,
              progress,
            )!;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (showBack)
                  Positioned(
                    left: 0,
                    top: 0,
                    width: 48,
                    height: 48,
                    child: RoundGlassBackButton(
                      size: 48,
                      liquidMaterial: true,
                      liquidBackingColor: backing,
                      liquidForegroundProtection: translucentOnScroll
                          ? backingOpacity * .12
                          : 0,
                      onTap: onBack,
                      buttonKey: backKey,
                    ),
                  ),
                if (trailing != null)
                  Positioned(
                    right: 0,
                    top: 0,
                    width: trailingWidth,
                    height: 50,
                    child: trailing!,
                  ),
                Positioned(
                  left: safeLeft,
                  right: safeRight,
                  top: titleTop,
                  height: titleAreaHeight,
                  child: Align(
                    alignment: alignment,
                    child: IgnorePointer(
                      child: Semantics(
                        header: true,
                        child: LiquidNavigationGlass(
                          strength: protectLensContent
                              ? progress.clamp(.65 * backingOpacity, 1.0)
                              : progress,
                          backingColor: backing,
                          foregroundProtection: translucentOnScroll
                              ? backingOpacity * .12
                              : 0,
                          padding: EdgeInsets.symmetric(
                            horizontal: lerpDouble(8, 13, progress)!,
                            vertical: lerpDouble(4, 8, progress)!,
                          ),
                          child: protectLensContent
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: titleText,
                                )
                              : titleText,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
    },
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
    required this.fitTitle,
    required this.preferSingleLine,
  });

  final String title;
  final Key? titleKey;
  final TextStyle style;
  final double maxHeight;
  final bool fitTitle;
  final bool preferSingleLine;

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
      // Prefer a whole short label on one line while it can still be shown
      // at a readable size. Longer labels and large text can wrap as before.
      final singleLine =
          preferSingleLine &&
          (fitsNaturally ||
              (scaler.scale(baseSize) * laneWidth >= 16 * natural.width &&
                  scaler.scale(baseSize) * maxHeight >= 16 * natural.height));

      // Only the long-title path performs the bounded width search. At a
      // narrow accessibility viewport, reduce font size just enough to keep
      // two complete lines inside the existing fixed reader header clearance.
      if (!fitsNaturally && !singleLine) {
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
              width: singleLine ? null : chosenWidth,
              child: Text(
                title,
                key: titleKey,
                textAlign: TextAlign.center,
                softWrap: singleLine ? false : null,
                maxLines: fitTitle ? null : 2,
                overflow: fitTitle
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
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

/// Only independent controls own material. The scroll-under viewport paints
/// content behind those lenses without a full-width toolbar or scrim.
class FloatingPageOverlay extends StatelessWidget {
  const FloatingPageOverlay({
    super.key,
    required this.header,
    required this.child,
    this.protectScrollUnder = true,
    this.collapseOnScroll = false,
  });
  final Widget header, child;

  /// Readers and pages with an existing bounded viewport retain their own
  /// artwork/gesture geometry instead of receiving another clipping boundary.
  final bool protectScrollUnder;
  final bool collapseOnScroll;
  static const double bodyTopPadding = 12;
  static double contentInset(BuildContext context) =>
      _FloatingHeaderLayout.maybeOf(context)?.expandedContentInset ??
      28 +
          (MediaQuery.textScalerOf(context).scale(22) * 1.15 + 16).clamp(
            50,
            double.infinity,
          );

  static double expandedHeaderHeight(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final expandedTitleHeight = (scaler.scale(32) * 1.1 + 8).clamp(48.0, 180.0);
    final collapsed = collapsedHeaderHeight(context);
    return (expandedTitleTop(context) + expandedTitleHeight + 12)
        .clamp(110.0, double.infinity)
        .toDouble()
        .clamp(collapsed, double.infinity);
  }

  // At larger text sizes the title fills its line box. Keep its glyphs below
  // the 50 dp action row while retaining the higher normal-size placement.
  static double expandedTitleTop(BuildContext context) {
    final textHeight = MediaQuery.textScalerOf(context).scale(32) * 1.1;
    final areaHeight = (textHeight + 8).clamp(48.0, 180.0);
    return (51 - (areaHeight - textHeight) / 2).clamp(44.0, double.infinity);
  }

  static double collapsedHeaderHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(22) * 1.1 + 16)
          .clamp(50.0, 120.0)
          .toDouble();

  @override
  Widget build(BuildContext context) {
    if (collapseOnScroll) {
      return _ScrollAwareFloatingPageOverlay(
        header: header,
        protectScrollUnder: protectScrollUnder,
        child: child,
      );
    }
    return _buildStack(header);
  }

  Widget _buildStack(Widget visibleHeader) => ClipRect(
    child: Stack(
      children: [
        Positioned.fill(
          child: protectScrollUnder
              ? FloatingPageContentViewport(child: child)
              : child,
        ),
        Positioned(top: 8, left: 18, right: 18, child: visibleHeader),
      ],
    ),
  );
}

class _ScrollAwareFloatingPageOverlay extends StatefulWidget {
  const _ScrollAwareFloatingPageOverlay({
    required this.header,
    required this.child,
    required this.protectScrollUnder,
  });
  final Widget header;
  final Widget child;
  final bool protectScrollUnder;

  @override
  State<_ScrollAwareFloatingPageOverlay> createState() =>
      _ScrollAwareFloatingPageOverlayState();
}

class _ScrollAwareFloatingPageOverlayState
    extends State<_ScrollAwareFloatingPageOverlay> {
  final ValueNotifier<double> _progress = ValueNotifier(0);
  static const double collapseDistance = 104;

  void _readOffset(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return;
    final next = (metrics.pixels / collapseDistance).clamp(0.0, 1.0);
    if ((next - _progress.value).abs() > .001) _progress.value = next;
  }

  bool _onScroll(ScrollNotification notification) {
    _readOffset(notification.metrics, notification.depth);
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    _readOffset(notification.metrics, notification.depth);
    return false;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FloatingHeaderLayout(
    expandedContentInset: FloatingPageOverlay.expandedHeaderHeight(context) + 8,
    progress: _progress,
    child: NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: widget.protectScrollUnder
                    ? FloatingPageContentViewport(child: widget.child)
                    : widget.child,
              ),
              Positioned(top: 8, left: 18, right: 18, child: widget.header),
            ],
          ),
        ),
      ),
    ),
  );
}

class _FloatingHeaderLayout extends InheritedWidget {
  const _FloatingHeaderLayout({
    required this.expandedContentInset,
    required this.progress,
    required super.child,
  });
  final double expandedContentInset;
  final ValueListenable<double> progress;

  static _FloatingHeaderLayout? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FloatingHeaderLayout>();

  @override
  bool updateShouldNotify(_FloatingHeaderLayout oldWidget) =>
      oldWidget.expandedContentInset != expandedContentInset ||
      oldWidget.progress != progress;
}

/// Floating scroll views manage native reveal clearance without a paint strip.
/// Fixed layouts retain a bounded content area below the controls; their page
/// background remains behind the independent lenses.
class FloatingPageContentViewport extends StatelessWidget {
  const FloatingPageContentViewport({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child is FloatingPageScrollView
      ? child
      : Padding(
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

/// A transparent pinned obstruction lets rows scroll continuously beneath the
/// independent lenses. Flutter's viewport uses the same obstruction to reveal
/// focused/semantic targets below the controls, without a painted toolbar.
class FloatingPageScrollView extends StatelessWidget {
  FloatingPageScrollView({
    super.key,
    List<Widget> children = const [],
    Widget? child,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.underlapAtRest = false,
    this.underlapOnScroll = false,
  }) : delegate = SliverChildListDelegate(child == null ? children : [child]),
       slivers = null;

  FloatingPageScrollView.builder({
    super.key,
    required IndexedWidgetBuilder itemBuilder,
    required int itemCount,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.underlapAtRest = false,
    this.underlapOnScroll = false,
  }) : delegate = SliverChildBuilderDelegate(
         itemBuilder,
         childCount: itemCount,
       ),
       slivers = null;

  FloatingPageScrollView.separated({
    super.key,
    required IndexedWidgetBuilder itemBuilder,
    required IndexedWidgetBuilder separatorBuilder,
    required int itemCount,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.underlapAtRest = false,
    this.underlapOnScroll = false,
  }) : delegate = ListView.separated(
         itemBuilder: itemBuilder,
         separatorBuilder: separatorBuilder,
         itemCount: itemCount,
       ).childrenDelegate,
       slivers = null;

  const FloatingPageScrollView.slivers({
    super.key,
    required List<Widget> this.slivers,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.underlapAtRest = false,
    this.underlapOnScroll = false,
  }) : delegate = null;

  final SliverChildDelegate? delegate;
  final List<Widget>? slivers;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;
  final bool underlapAtRest;
  final bool underlapOnScroll;

  @override
  Widget build(BuildContext context) {
    final clearance =
        FloatingPageOverlay.contentInset(context) -
        FloatingPageOverlay.bodyTopPadding;
    return CustomScrollView(
      controller: controller,
      slivers: [
        if (underlapAtRest || underlapOnScroll)
          _FloatingHeaderObstruction(extent: clearance),
        if (!underlapAtRest)
          SliverPersistentHeader(
            pinned: !underlapOnScroll,
            delegate: _FloatingHeaderClearance(clearance),
          ),
        if (slivers != null)
          ...slivers!
        else
          SliverPadding(
            padding: padding,
            sliver: SliverList(delegate: delegate!),
          ),
      ],
    );
  }
}

class _FloatingHeaderClearance extends SliverPersistentHeaderDelegate {
  _FloatingHeaderClearance(this.extent);
  final double extent;
  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => const SizedBox.expand();
  @override
  bool shouldRebuild(_FloatingHeaderClearance oldDelegate) =>
      oldDelegate.extent != extent;
}

// Only decorative leading artwork may begin under the controls at rest. The
// obstruction paints nothing and owns no gestures. Later actions still reveal
// below it through RenderViewport's native maxScrollObstructionExtent handling.
class _FloatingHeaderObstruction extends LeafRenderObjectWidget {
  const _FloatingHeaderObstruction({required this.extent});
  final double extent;
  @override
  RenderSliver createRenderObject(BuildContext context) =>
      _RenderFloatingHeaderObstruction(extent);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFloatingHeaderObstruction renderObject,
  ) => renderObject.extent = extent;
}

class _RenderFloatingHeaderObstruction extends RenderSliver {
  _RenderFloatingHeaderObstruction(this._extent);
  double _extent;
  set extent(double value) {
    if (_extent == value) return;
    _extent = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    geometry = SliverGeometry(
      scrollExtent: 0,
      layoutExtent: 0,
      paintExtent: _extent.clamp(0, constraints.remainingPaintExtent),
      maxPaintExtent: _extent,
      maxScrollObstructionExtent: _extent,
      hitTestExtent: 0,
    );
  }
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
