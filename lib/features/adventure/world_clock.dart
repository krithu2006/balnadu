import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Device-local scenery only. Recompute the calendar boundary after DST,
/// manual clock changes, returning from a game and resuming the app.
class WorldClock extends ValueNotifier<bool> with WidgetsBindingObserver {
  WorldClock(this.now) : super(isNight(now())) {
    WidgetsBinding.instance.addObserver(this);
    _clocks.add(this);
    if (_clocks.length == 1) {
      _changes.setMethodCallHandler((call) async {
        for (final clock in _clocks.toList()) {
          clock.refresh();
        }
      });
    }
  }
  @visibleForTesting
  static DateTime Function()? overrideNow;
  static DateTime localTime() => overrideNow?.call() ?? DateTime.now();
  final DateTime Function() now;
  static final _clocks = <WorldClock>{};
  static const _changes = MethodChannel('balnadu/world_clock');
  Timer? _timer;
  bool _visible = false, _foreground = true;
  static bool isNight(DateTime time) => time.hour < 6 || time.hour >= 18;
  void show(bool visible) {
    _visible = visible;
    refresh();
  }

  void refresh() {
    _timer?.cancel();
    if (!_visible || !_foreground) return;
    final t = now();
    final next = DateTime(
      t.year,
      t.month,
      t.day + (t.hour >= 18 ? 1 : 0),
      isNight(t) ? 6 : 18,
    );
    _timer = Timer(next.difference(t), refresh);
    value = isNight(t);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    refresh();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => refresh();
  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _clocks.remove(this);
    if (_clocks.isEmpty) {
      _changes.setMethodCallHandler(null);
    }
    super.dispose();
  }
}

/// Fade in only once decoded, retaining the previous image during loading.
class Scenery extends StatefulWidget {
  const Scenery(
    this.name, {
    super.key,
    required this.width,
    required this.fit,
    this.composeFrame,
  });
  final String name;
  final int width;
  final BoxFit fit;

  /// Switches an interactive scene and its coordinates together after decode.
  final Widget Function(String name, Widget image)? composeFrame;
  @override
  State<Scenery> createState() => _SceneryState();
}

class _SceneryState extends State<Scenery> {
  ImageProvider? previous;
  (String, int)? _displayed;
  ImageProvider get current => ResizeImage(
    AssetImage('assets/adventure/world/${widget.name}.webp'),
    width: widget.width,
  );
  @override
  void didUpdateWidget(Scenery old) {
    super.didUpdateWidget(old);
    if (widget.composeFrame == null &&
        (old.name != widget.name || old.width != widget.width)) {
      previous = old.width == widget.width && old.name != widget.name
          ? ResizeImage(
              AssetImage('assets/adventure/world/${old.name}.webp'),
              width: old.width,
            )
          : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final compose = widget.composeFrame;
    if (compose != null) {
      return Image(
        image: current,
        fit: widget.fit,
        excludeFromSemantics: true,
        frameBuilder: (_, child, frame, _) {
          if (frame != null) {
            _displayed = (widget.name, widget.width);
            return compose(widget.name, child);
          }
          final displayed = _displayed;
          if (displayed == null) return child;
          final (name, width) = displayed;
          return compose(
            name,
            Image(
              image: ResizeImage(
                AssetImage('assets/adventure/world/$name.webp'),
                width: width,
              ),
              fit: widget.fit,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
          );
        },
      );
    }

    final old = previous;
    return Image(
      image: current,
      fit: widget.fit,
      excludeFromSemantics: true,
      frameBuilder: old == null || reduced
          ? null
          : (context, child, frame, sync) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                    image: old,
                    fit: widget.fit,
                    excludeFromSemantics: true,
                  ),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(widget.name),
                    tween: Tween(begin: 0, end: frame == null ? 0 : 1),
                    duration: const Duration(milliseconds: 200),
                    curve: const Cubic(.23, 1, .32, 1),
                    onEnd: () {
                      if (frame != null && previous == old) {
                        setState(() => previous = null);
                      }
                    },
                    builder: (_, opacity, child) =>
                        Opacity(opacity: opacity, child: child),
                    child: child,
                  ),
                ],
              );
            },
    );
  }
}
