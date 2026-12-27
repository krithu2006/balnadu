import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// Profile-only material tones. These do not alter the application's palette.
class ProfileGlassTones {
  const ProfileGlassTones._();

  /// This is sampled over the live route through [GlassSurface]'s
  /// clipped backdrop filter. The light fill is deliberately far below the
  /// dense cream fill previously used by the Profile sheets.
  static Color dialogFill(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppColors.creamCard.withValues(alpha: dark ? .50 : .28);
  }

  /// For Profile cards sitting on a live atmospheric page. Individual cards
  /// may choose whether a bounded filter is justified by the scene behind.
  static Color cardFill(BuildContext context, {bool prominent = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppColors.creamCard.withValues(
      alpha: dark ? (prominent ? .62 : .50) : (prominent ? .44 : .30),
    );
  }

  static Color barrier(BuildContext context) => Colors.black.withValues(
    alpha: Theme.of(context).brightness == Brightness.dark ? .30 : .14,
  );
}

/// Opens a content-sized, centered Profile dialog. [builder] supplies only
/// content; this route owns its one glass material, clipping and modal barrier.
/// A second dialog may be pushed above the first (for example badge details).
Future<T?> showProfileGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  double maxWidth = 520,
  double maxHeightFactor = .84,
  bool useRootNavigator = true,
}) {
  assert(maxWidth > 0);
  assert(maxHeightFactor > 0 && maxHeightFactor <= 1);
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final route = _ProfileGlassDialogRoute<T>(
    pageBuilder: (routeContext, _, _) => ProfileGlassDialog(
      maxWidth: maxWidth,
      maxHeightFactor: maxHeightFactor,
      child: builder(routeContext),
    ),
    barrierDismissible: barrierDismissible,
    barrierColor: ProfileGlassTones.barrier(context),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    reducedMotion:
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context),
  );
  return navigator.push<T>(route);
}

/// The physical Profile popup. It can also be used inside an existing centered
/// route; the spring is active when presented by [showProfileGlassDialog].
class ProfileGlassDialog extends StatelessWidget {
  const ProfileGlassDialog({
    super.key,
    required this.child,
    this.maxWidth = 520,
    this.maxHeightFactor = .84,
  });

  final Widget child;
  final double maxWidth;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final transition = route is _ProfileGlassDialogRoute
        ? route.progress
        : const AlwaysStoppedAnimation<double>(1);
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (route is _ProfileGlassDialogRoute) {
      route.updateReducedMotion(reduced);
    }

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(maxWidth, constraints.maxWidth);
            final height = constraints.maxHeight * maxHeightFactor;
            return Center(
              child: SizedBox(
                width: width,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: height),
                  child: AnimatedBuilder(
                    animation: transition,
                    child: Material(
                      type: MaterialType.transparency,
                      child: SingleChildScrollView(
                        key: const ValueKey('profile-glass-dialog-scroll'),
                        primary: false,
                        physics: const ClampingScrollPhysics(),
                        child: child,
                      ),
                    ),
                    builder: (context, content) {
                      final t = transition.value.clamp(0.0, 1.04);
                      final contentOpacity = reduced
                          ? t.clamp(0.0, 1.0)
                          : ((t - .38) / .62).clamp(0.0, 1.0);
                      // Establish the frosted surface before revealing text.
                      // A slowly fading backdrop filter exposes sharp source
                      // text beneath the opening dialog and looks like a
                      // double image; the content can still reveal later.
                      final materialOpacity = reduced
                          ? t.clamp(0.0, 1.0)
                          : (t / .42).clamp(0.0, 1.0);
                      final radius = BorderRadius.circular(
                        lerpDouble(22, 28, t.clamp(0.0, 1.0))!,
                      );
                      return Semantics(
                        scopesRoute: true,
                        explicitChildNodes: true,
                        child: Transform.scale(
                          scale: reduced ? 1 : .94 + .06 * t,
                          alignment: Alignment.center,
                          child: Opacity(
                            opacity: materialOpacity,
                            child: GlassSurface(
                              lens: Lens.menu,
                              key: const ValueKey('profile-glass-dialog'),
                              blurSigma: 14,
                              fill: ProfileGlassTones.dialogFill(context),
                              borderRadius: radius,
                              boxShadow: AppColors.glassShadowLifted,
                              child: Opacity(
                                opacity: contentOpacity,
                                child: content,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A local route keeps one reversible spring progress for panel and barrier.
/// Navigator.pop, barrier taps, Back and Escape all use the same close path.
class _ProfileGlassDialogRoute<T> extends RawDialogRoute<T> {
  _ProfileGlassDialogRoute({
    required super.pageBuilder,
    required super.barrierDismissible,
    required Color barrierColor,
    required String barrierLabel,
    required this._reducedMotion,
  }) : super(
         barrierColor: barrierColor,
         barrierLabel: barrierLabel,
         transitionDuration: Duration.zero,
         transitionBuilder: (context, animation, secondaryAnimation, child) =>
             child,
       );

  static final _openingSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
    ratio: .94,
  );
  static final _closingSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 480,
    ratio: .94,
  );

  late final AnimationController _progress;
  bool _reducedMotion;
  bool _closing = false;
  bool _allowFinalPop = false;
  bool _disposed = false;
  bool _finishScheduled = false;
  bool _popRequestedThisTurn = false;
  int _generation = 0;
  T? _pendingResult;

  Animation<double> get progress => _progress.view;

  @override
  AnimationController createAnimationController() {
    _progress = AnimationController.unbounded(
      vsync: navigator!,
      value: 0,
      debugLabel: 'Profile centered glass dialog spring',
    );
    return super.createAnimationController();
  }

  @override
  TickerFuture didPush() {
    final result = super.didPush();
    _retarget(1);
    return result;
  }

  void _retarget(double target) {
    final generation = ++_generation;
    _finishScheduled = false;
    if (_reducedMotion) {
      // Short opacity-only transition: no spring or spatial change.
      final ticker = _progress.animateTo(
        target,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
      );
      ticker.whenCompleteOrCancel(() {
        if (_disposed || generation != _generation) return;
        if (target == 0 && _closing) _scheduleFinalPop(generation);
      });
      return;
    }
    final velocity = _progress.velocity;
    final ticker = _progress.animateWith(
      SpringSimulation(
        target == 1 ? _openingSpring : _closingSpring,
        _progress.value,
        target,
        velocity,
        tolerance: const Tolerance(distance: .001, velocity: .01),
        snapToEnd: true,
      ),
    );
    ticker.whenCompleteOrCancel(() {
      if (_disposed || generation != _generation) return;
      if (target == 0 && _closing && _progress.value == 0) {
        _scheduleFinalPop(generation);
      }
    });
  }

  @override
  bool didPop(T? result) {
    if (_allowFinalPop) return super.didPop(result);
    if (_disposed) return false;
    // A structural Navigator.popUntil may retry synchronously while the
    // animation route is still current. Let that explicit stack unwind finish.
    if (_closing && _popRequestedThisTurn) {
      ++_generation;
      _allowFinalPop = true;
      _pendingResult = null;
      return super.didPop(null);
    }
    _popRequestedThisTurn = true;
    scheduleMicrotask(() => _popRequestedThisTurn = false);
    if (!_closing) {
      _pendingResult = result;
      _closing = true;
      _retarget(0);
    }
    return false;
  }

  void _scheduleFinalPop(int generation) {
    if (_finishScheduled || _disposed || generation != _generation) return;
    _finishScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _finishScheduled = false;
      if (_disposed || generation != _generation || !_closing || !isCurrent) {
        return;
      }
      _allowFinalPop = true;
      navigator?.pop<T>(_pendingResult);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void didPopNext(Route<dynamic> nextRoute) {
    super.didPopNext(nextRoute);
    if (_closing && _progress.value == 0) _scheduleFinalPop(_generation);
  }

  @override
  Widget buildModalBarrier() => AnimatedBuilder(
    animation: _progress,
    builder: (context, _) => ModalBarrier(
      color: Color.lerp(
        Colors.transparent,
        ProfileGlassTones.barrier(context),
        _progress.value.clamp(0.0, 1.0),
      ),
      dismissible: barrierDismissible,
      semanticsLabel: barrierDismissible ? barrierLabel : null,
      barrierSemanticsDismissible: barrierDismissible && semanticsDismissible,
    ),
  );

  void updateReducedMotion(bool reduced) {
    if (_reducedMotion == reduced) return;
    _reducedMotion = reduced;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && reduced) _retarget(_closing ? 0 : 1);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _progress.dispose();
    super.dispose();
  }
}
