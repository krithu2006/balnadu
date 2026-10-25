import 'package:flutter/material.dart';

/// A Home-local scroll edge material behind the original fixed brand header.
///
/// The original scrollable and positioned header keep their layout and input.
/// Scroll notifications update only this short band's paint; no controller,
/// scroll physics, whole-Home rebuild or backdrop filter is introduced.
class HomeScrollUnderHeader extends StatefulWidget {
  const HomeScrollUnderHeader({
    super.key,
    required this.backgroundColor,
    required this.scrollable,
    required this.header,
  });

  final Color backgroundColor;
  final Widget scrollable;
  final Widget header;

  @override
  State<HomeScrollUnderHeader> createState() => _HomeScrollUnderHeaderState();
}

class _HomeHeaderPaintChanges extends ChangeNotifier {
  void changed() => notifyListeners();
}

class _HomeScrollUnderHeaderState extends State<HomeScrollUnderHeader> {
  final _paintChanges = _HomeHeaderPaintChanges();
  final _scrollableKey = GlobalKey();
  ScrollableState? _outerScrollable;
  double _materialOpacity = 0;

  double _opacityFor(ScrollMetrics metrics) {
    final t = ((metrics.pixels - metrics.minScrollExtent) / 24)
        .clamp(0.0, 1.0)
        .toDouble();
    // A scroll-linked smoothstep has no delayed or independently running tail.
    return t * t * (3 - 2 * t);
  }

  void _readMetrics(ScrollMetrics metrics, int depth) {
    // The continuation shelf is a separate horizontal viewport. Its gestures
    // must not change the material driven by Home's outer vertical viewport.
    if (depth != 0 || metrics.axis != Axis.vertical) return;
    final next = _opacityFor(metrics);
    if (next == _materialOpacity) return;
    _materialOpacity = next;
    _paintChanges.changed();
  }

  double _readPaintOpacity() {
    if (_outerScrollable?.mounted != true) {
      // Initial metrics notifications arrive after the first frame. Find the
      // real outer position once, after layout, so PageStorage restoration is
      // protected on its very first paint without replacing its controller.
      void visit(Element element) {
        if (_outerScrollable?.mounted == true) return;
        if (element is StatefulElement && element.state is ScrollableState) {
          final state = element.state as ScrollableState;
          if (axisDirectionToAxis(state.axisDirection) == Axis.vertical) {
            _outerScrollable = state;
            return;
          }
        }
        element.visitChildElements(visit);
      }

      _scrollableKey.currentContext?.visitChildElements(visit);
    }
    final position = _outerScrollable?.position;
    if (position != null &&
        position.hasPixels &&
        position.hasContentDimensions) {
      _materialOpacity = _opacityFor(position);
    }
    return _materialOpacity;
  }

  @override
  void dispose() {
    _paintChanges.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            // Includes PageStorage-restored positions and viewport changes.
            _readMetrics(notification.metrics, notification.depth);
            return false;
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              _readMetrics(notification.metrics, notification.depth);
              return false;
            },
            child: KeyedSubtree(key: _scrollableKey, child: widget.scrollable),
          ),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 88,
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              key: const ValueKey('home_header_scroll_under_paint'),
              painter: _HomeHeaderMaterialPainter(
                changes: _paintChanges,
                readOpacity: _readPaintOpacity,
                color: widget.backgroundColor,
              ),
            ),
          ),
        ),
      ),
      widget.header,
    ],
  );
}

class _HomeHeaderMaterialPainter extends CustomPainter {
  _HomeHeaderMaterialPainter({
    required this.changes,
    required this.readOpacity,
    required this.color,
  }) : super(repaint: changes);

  final Listenable changes;
  final double Function() readOpacity;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = readOpacity();
    // At the top, draw nothing at all: the approved artwork/background remains
    // visible through the original unwrapped wordmark exactly as before.
    if (alpha == 0 || size.isEmpty) return;
    final bounds = Offset.zero & size;
    final fill = color.withValues(alpha: alpha);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fill, fill, color.withValues(alpha: 0)],
        stops: const [0, 64 / 88, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, paint);

    // Keep the opaque logo guard above 64 dp completely untouched. The short
    // feather carries the material's light catch and contact depth instead of
    // placing a bright outline or a blurred sheet across the story artwork.
    final feather = Rect.fromLTRB(0, 64, size.width, size.height);
    if (feather.isEmpty) return;
    final dark = color.computeLuminance() < .25;
    canvas.save();
    canvas.clipRect(feather);
    canvas.drawRect(
      feather,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: alpha * (dark ? .09 : .035)),
            Colors.black.withValues(alpha: 0),
          ],
          stops: const [0, .28, 1],
        ).createShader(feather),
    );
    // The rim dissolves at the sides and with scroll progress. It stays inside
    // the existing fade, so the header never acquires a hard rectangular edge.
    canvas.drawLine(
      const Offset(0, 65.5),
      Offset(size.width, 65.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .75
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: alpha * (dark ? .12 : .24)),
            Colors.white.withValues(alpha: alpha * (dark ? .065 : .12)),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, .24, .7, 1],
        ).createShader(feather),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HomeHeaderMaterialPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.changes != changes ||
      oldDelegate.readOpacity != readOpacity;
}
