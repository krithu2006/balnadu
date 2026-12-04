import 'package:flutter/material.dart';

/// A one-shot emphasis for an earned symbol on an existing surface.
class AchievementReveal extends StatelessWidget {
  const AchievementReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 800),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: .72 + .28 * value,
        child: Transform.scale(scale: .93 + .07 * value, child: child),
      ),
    );
  }
}
