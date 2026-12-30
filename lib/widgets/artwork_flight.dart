import 'package:flutter/material.dart';
import 'balnadu_motion.dart';
import '../theme/app_theme.dart';

/// A route-local tag distinguishes the featured copy of a book from its
/// shelf and search copies. Only artwork leaves its layout during a flight.
class ArtworkFlight extends StatelessWidget {
  const ArtworkFlight({
    super.key,
    required this.tag,
    required this.radius,
    required this.child,
    this.reader = false,
  });
  static const _travel = Interval(.12, .82, curve: Curves.easeInOut);
  final Object tag;
  final double radius;
  final bool reader;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (BalnaduMotion.reduced(context)) return child;
    return Hero(
      tag: tag,
      transitionOnUserGestures: true,
      // The default flipped reverse curve moves the cover across the title
      // while the title is still opaque. Match the route in either direction.
      curve: _travel,
      reverseCurve: _travel,
      createRectTween: (begin, end) => RectTween(begin: begin, end: end),
      placeholderBuilder: (_, size, _) => _FlightSpace(size),
      flightShuttleBuilder: _shuttle,
      child: child,
    );
  }

  static Widget _shuttle(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    ArtworkFlight endpoint(BuildContext c) =>
        c.findAncestorWidgetOfExactType<ArtworkFlight>()!;
    final push = direction == HeroFlightDirection.push;
    final start = endpoint(push ? from : to);
    final end = endpoint(push ? to : from);
    // The reader endpoint is transparent. Its real page, zoom state and
    // controls stay mounted below the cover as the cover dissolves.
    final reading = end.reader;
    // A retained list item can be mounted just outside the viewport.
    // Never fly toward its invisible cache extent on the return journey.
    if (!push) {
      final box = to.findRenderObject() as RenderBox?;
      if (box != null &&
          box.hasSize &&
          !(box.localToGlobal(Offset.zero) & box.size).overlaps(
            Offset.zero & MediaQuery.sizeOf(context),
          )) {
        return FadeTransition(opacity: animation, child: end.child);
      }
    }
    // Only the outer clip should round the moving image. A second fixed
    // endpoint clip produces a visible step when the flight lands.
    Widget image(ArtworkFlight item) => switch (item.child) {
      ClipRRect(:final child?) => child,
      final other => other,
    };
    final mix = animation.drive(
      CurveTween(
        curve: reading
            ? const Interval(.08, .62)
            : const Interval(.04, .32, curve: Curves.easeInOut),
      ),
    );
    final source = image(start);
    final target = image(end);
    // Retain the source until a decoded destination frame exists. Once
    // ready, crossfade inside the same clip even for different aspect ratios.
    final art = reading
        ? FadeTransition(opacity: ReverseAnimation(mix), child: source)
        : target is Image
        ? Image(
            image: target.image,
            fit: target.fit,
            alignment: target.alignment,
            errorBuilder: target.errorBuilder,
            frameBuilder: (_, child, frame, _) => frame == null
                ? source
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      // The arriving image covers an opaque backing so
                      // mismatched cover proportions cannot leave a halo.
                      AnimatedBuilder(
                        animation: mix,
                        child: source,
                        builder: (_, child) =>
                            Offstage(offstage: mix.value == 1, child: child),
                      ),
                      FadeTransition(
                        opacity: mix,
                        child: ColoredBox(color: AppColors.cream, child: child),
                      ),
                    ],
                  ),
          )
        : target;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        child: art,
        builder: (_, child) => ClipRRect(
          borderRadius: BorderRadius.circular(
            start.radius +
                (end.radius - start.radius) *
                    Curves.easeInOut.transform(animation.value.clamp(0.0, 1.0)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Use the actual page viewport as a flight target without moving its
/// gesture recognizers, GlobalKeys, or controller into Navigator's overlay.
class ReaderEntrance extends StatelessWidget {
  const ReaderEntrance({super.key, required this.tag, required this.child});
  final Object? tag;
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      tag == null || BalnaduMotion.reduced(context)
      ? child
      : Stack(
          fit: StackFit.expand,
          children: [
            child,
            Positioned.fill(
              child: IgnorePointer(
                child: ArtworkFlight(
                  tag: tag!,
                  radius: 0,
                  reader: true,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        );
}

/// The artwork is in Navigator's overlay. Cover the previous route with
/// opaque paper before revealing the new controls. Reversing the route
/// reverses the same two intervals, including during an interrupted push.
class ArtworkArrival extends StatelessWidget {
  const ArtworkArrival({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (!enabled || animation == null || BalnaduMotion.reduced(context)) {
      return child;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          key: const ValueKey('artwork_paper'),
          opacity: animation.drive(
            CurveTween(curve: const Interval(0, .24, curve: Curves.easeOut)),
          ),
          child: ColoredBox(color: AppColors.cream.withAlpha(255)),
        ),
        FadeTransition(
          key: const ValueKey('artwork_content'),
          opacity: animation.drive(
            CurveTween(
              curve: const Interval(.38, .90, curve: Curves.easeInOut),
            ),
          ),
          child: child,
        ),
      ],
    );
  }
}

/// A covered page stays laid out for Hero's return measurement, but does not
/// repaint its full glass stack behind opaque paper. No cached page bitmap.
class ArtworkStage extends StatefulWidget {
  const ArtworkStage({super.key, required this.child});
  final Widget child;
  @override
  State<ArtworkStage> createState() => _ArtworkStageState();
}

class _ArtworkStageState extends State<ArtworkStage> {
  final visibility = ProxyAnimation(kAlwaysCompleteAnimation);
  int spaces = 0;
  Animation<double>? secondary;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    secondary = ModalRoute.of(context)?.secondaryAnimation;
    sync();
  }

  void sync() {
    visibility.parent = spaces == 0 || secondary == null
        ? kAlwaysCompleteAnimation
        : ReverseAnimation(
            secondary!.drive(CurveTween(curve: const Interval(.25, .26))),
          );
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: visibility, child: widget.child);
  @override
  void dispose() {
    visibility.parent = null;
    super.dispose();
  }
}

class _FlightSpace extends StatefulWidget {
  const _FlightSpace(this.size);
  final Size size;
  @override
  State<_FlightSpace> createState() => _FlightSpaceState();
}

class _FlightSpaceState extends State<_FlightSpace> {
  _ArtworkStageState? stage;
  @override
  void initState() {
    super.initState();
    stage = context.findAncestorStateOfType<_ArtworkStageState>();
    stage?.spaces++;
    stage?.sync();
  }

  @override
  void dispose() {
    stage?.spaces--;
    stage?.sync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(size: widget.size);
}
