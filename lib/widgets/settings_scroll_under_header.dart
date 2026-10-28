import 'package:flutter/material.dart';

import 'floating_page_header.dart';

/// Settings-only scroll edge. Its controller repaints this short band without
/// rebuilding the Settings list or changing its gestures and layout.
class SettingsScrollUnderProtection extends StatelessWidget {
  const SettingsScrollUnderProtection({
    super.key,
    required this.scrollController,
  });

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final opaqueHeight = (FloatingPageOverlay.contentInset(context) - 20).clamp(
      64.0,
      120.0,
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            height: opaqueHeight + 40,
            child: CustomPaint(
              key: const ValueKey('settings_scroll_under_protection'),
              painter: _SettingsScrollUnderPainter(
                scrollController,
                Theme.of(context).scaffoldBackgroundColor,
                opaqueHeight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsScrollUnderPainter extends CustomPainter {
  _SettingsScrollUnderPainter(
    this.scrollController,
    this.background,
    this.opaqueHeight,
  ) : super(repaint: scrollController);

  final ScrollController scrollController;
  final Color background;
  final double opaqueHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (!scrollController.hasClients || size.isEmpty) return;
    final position = scrollController.position;
    if (!position.hasPixels) return;
    final t = ((position.pixels - position.minScrollExtent) / 16)
        .clamp(0.0, 1.0)
        .toDouble();
    if (t == 0) return;
    final opacity = t * t * (3 - 2 * t);
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            background.withValues(alpha: opacity),
            background.withValues(alpha: opacity),
            background.withValues(alpha: 0),
          ],
          stops: [0, opaqueHeight / size.height, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(covariant _SettingsScrollUnderPainter oldDelegate) =>
      oldDelegate.scrollController != scrollController ||
      oldDelegate.background != background ||
      oldDelegate.opaqueHeight != opaqueHeight;
}
