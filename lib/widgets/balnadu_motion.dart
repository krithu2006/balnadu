import 'package:flutter/material.dart';

/// Maximum travel in logical pixels, axial stretch and extra compression.
/// The same input drives each control, with less travel on reading surfaces.
enum TouchResponse {
  glass(5.5, .063, .021),
  card(2.2, .021, .009),
  reader(1.8, .018, .007),
  game(5, .058, .024);

  const TouchResponse(this.travel, this.stretch, this.squeeze);
  final double travel, stretch, squeeze;
}

/// Motion has no palette of its own. Haptic intensity and rate limits stay with
/// HapticEventMapping and HapticEventPolicy, never with an animation ticker.
abstract final class BalnaduMotion {
  static const press = Duration(milliseconds: 100);
  static const fade = Duration(milliseconds: 160);
  static const disclosure = Duration(milliseconds: 180);
  static const component = Duration(milliseconds: 210);
  static const sheet = Duration(milliseconds: 260);
  static const route = Duration(milliseconds: 300);
  // The manuscript handoff and magnifier pause use the same half-turn.
  static const pageTurn = Duration(milliseconds: 500);
  static const artwork = Duration(milliseconds: 360);
  static const lens = Duration(milliseconds: 340);
  static const stagger = Duration(milliseconds: 40);
  static const tabDistance = 14.0;
  static const controlScale = .97, cardScale = .983, inlineScale = .988;
  static const maxSpeed = 1300.0, maxRelease = 14.0;
  static const unfold = Cubic(.2, .82, .26, 1.075);
  static const transfer = Cubic(.24, .68, .24, 1);
  static const enter = Cubic(.23, 1, .32, 1);
  static const settle = Curves.easeInOutCubic;
  static final pressSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 900,
    ratio: 1,
  );
  static final releaseSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: .78,
  );
  static const travelSpring = SpringDescription(
    mass: 1,
    stiffness: 600,
    damping: 49,
  );

  static SpringDescription strainSpring(double speed) =>
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: 420 + 260 * speed,
        ratio: .78 - .29 * speed,
      );

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? Duration.zero : normal;

  static AnimationStyle sheetStyle(BuildContext context) => reduced(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(duration: sheet, reverseDuration: component);
}

/// Keep DialogRoute's focus, barrier semantics, safe area and native back.
Future<T?> showMotionDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduced = BalnaduMotion.reduced(context);
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    animationStyle: reduced
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: BalnaduMotion.component,
            reverseDuration: BalnaduMotion.fade,
            curve: Curves.easeOutCubic,
          ),
    builder: (context) {
      final animation = ModalRoute.of(context)?.animation;
      final child = builder(context);
      if (reduced || animation == null) return child;
      return ScaleTransition(
        scale: animation
            .drive(CurveTween(curve: BalnaduMotion.unfold))
            .drive(Tween(begin: .938, end: 1.0)),
        child: child,
      );
    },
  );
}
