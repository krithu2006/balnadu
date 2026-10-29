import 'dart:ui';
import 'package:flutter/material.dart';
import '../../services/auth_copy.dart';
import '../glass.dart';

/// Opt-in styling: account settings and other shared controls keep their style.
class AuthGatewayScope extends InheritedWidget {
  const AuthGatewayScope({super.key, required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthGatewayScope>() != null;
  @override
  bool updateShouldNotify(AuthGatewayScope oldWidget) => false;
}

const authGatewayCurve = Cubic(.23, 1, .32, 1);
const authStoryArtwork = 'assets/stories/bahubali/banner.jpg';

/// Static light through the storybook window. No full-screen blur or ticker.
class AuthGatewayBackground extends StatelessWidget {
  const AuthGatewayBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ground = dark ? const Color(0xFF241F19) : const Color(0xFFFFF9EF);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  colors.secondary.withValues(alpha: .09),
                  ground,
                ),
                ground,
                Color.alphaBlend(
                  colors.tertiary.withValues(alpha: .09),
                  ground,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 60,
          left: 0,
          right: 0,
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.white.withValues(alpha: dark ? .22 : .18),
                    Colors.transparent,
                  ],
                  stops: const [0, .35, 1],
                ).createShader(rect),
                child: Image.asset(
                  authStoryArtwork,
                  fit: BoxFit.contain,
                  cacheWidth: 1200,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// One bounded backdrop filter for the form; fields themselves are unfiltered.
class AuthGlassPane extends StatelessWidget {
  const AuthGlassPane({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final contrast = MediaQuery.highContrastOf(context);
    return GlassSurface(
      key: const ValueKey('auth_glass_pane'),
      blurSigma: contrast ? 0 : 16,
      fill: contrast
          ? colors.surface
          : Colors.white.withValues(alpha: dark ? .035 : .28),
      borderRadius: BorderRadius.circular(28),
      padding: padding,
      sheen: false,
      border: Border.all(
        color: colors.onSurface.withValues(alpha: contrast ? .65 : .17),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? .12 : .04),
          blurRadius: 24,
          offset: const Offset(0, 6),
        ),
      ],
      child: child,
    );
  }
}

/// Auth modals need a denser light material over a dimmed route than page chrome.
/// This is local to the gateway; approved Profile/Settings glass is unchanged.
class AuthModalSurface extends StatelessWidget {
  const AuthModalSurface({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final contrast = MediaQuery.highContrastOf(context);
    final radius = BorderRadius.circular(28);
    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.surface.withValues(alpha: contrast ? 1 : (dark ? .86 : .94)),
            colors.surface.withValues(alpha: contrast ? 1 : (dark ? .72 : .84)),
          ],
        ),
      ),
      child: child,
    );
    if (!contrast) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: surface,
      );
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: colors.onSurface.withValues(alpha: contrast ? .65 : .18),
        ),
      ),
      child: ClipRRect(borderRadius: radius, child: surface),
    );
  }
}

class AuthStoryWindow extends StatelessWidget {
  const AuthStoryWindow({super.key});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: colors.secondary.withValues(alpha: .12),
              offset: const Offset(0, 7),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: .12),
              blurRadius: 25,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: AspectRatio(
            aspectRatio: 1200 / 675,
            child: Image.asset(
              authStoryArtwork,
              fit: BoxFit.contain,
              semanticLabel: authText('auth_story_art'),
              cacheWidth: 1200,
            ),
          ),
        ),
      ),
    );
  }
}

/// First entry only; child subtrees stay stable while opacity/translation change.
class AuthEntrance extends StatelessWidget {
  const AuthEntrance({
    super.key,
    required this.animation,
    required this.child,
    this.start = 0,
  });
  final Animation<double> animation;
  final Widget child;
  final double start;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      return child;
    }
    final progress = animation.drive(
      CurveTween(curve: Interval(start, 1, curve: authGatewayCurve)),
    );
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .025),
          end: Offset.zero,
        ).animate(progress),
        child: child,
      ),
    );
  }
}
