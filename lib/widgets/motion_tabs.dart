import 'package:flutter/material.dart';
import 'balnadu_motion.dart';

/// Lazily retain each tab and its scroll positions. Blend from the currently
/// painted weights, including when a third tab interrupts a reversal.
class MotionTabs extends StatefulWidget {
  const MotionTabs({super.key, required this.index, required this.pages});
  final int index;
  final List<Widget> pages;

  @override
  State<MotionTabs> createState() => _MotionTabsState();
}

class _MotionTabsState extends State<MotionTabs>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: BalnaduMotion.component,
    value: 1,
  );
  late final _visited = {widget.index};
  late List<double> _from = _target(widget.index);
  late List<double> _to = _target(widget.index);
  List<double> _target(int index) =>
      List.generate(widget.pages.length, (i) => i == index ? 1.0 : 0.0);
  List<double> _weights() {
    final t = BalnaduMotion.transfer.transform(_progress.value);
    return List.generate(_to.length, (i) => _from[i] + (_to[i] - _from[i]) * t);
  }

  @override
  void didUpdateWidget(MotionTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    _visited.add(widget.index);
    _from = _weights();
    _to = _target(widget.index);
    if (BalnaduMotion.reduced(context)) {
      _progress.value = 1;
    } else {
      _progress.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BalnaduMotion.reduced(context)) _progress.value = 1;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <int, Widget>{};
    for (final i in _visited) {
      final active = i == widget.index;
      pages[i] = HeroMode(
        enabled: active,
        child: TickerMode(
          enabled: active,
          child: ExcludeFocus(
            excluding: !active,
            child: ExcludeSemantics(
              excluding: !active,
              child: IgnorePointer(
                ignoring: !active,
                child: RepaintBoundary(child: widget.pages[i]),
              ),
            ),
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final weights = _weights();
        final center = weights.indexed.fold<double>(
          0,
          (sum, entry) => sum + entry.$1 * entry.$2,
        );
        // Normalize source-over alpha so the bottom page stays opaque.
        var total = 0.0;
        final layers = <Widget>[];
        for (final i in _visited) {
          // Skip the second full glass page below one alpha step. At this
          // point the compositor would round its effective opacity to zero.
          final visible = weights[i] >= .5 / 255;
          if (visible) total += weights[i];
          Widget layer = Transform.translate(
            offset: Offset(
              (i - center).clamp(-1, 1) * BalnaduMotion.tabDistance,
              0,
            ),
            transformHitTests: false,
            child: pages[i],
          );
          // The first layer always supplies the backdrop. Leave its glass
          // and the Home menu anchor outside an opacity layer.
          if (layers.isNotEmpty) {
            layer = Opacity(
              opacity: visible ? (weights[i] / total).clamp(0.0, 1.0) : 0,
              child: layer,
            );
          }
          layers.add(
            Offstage(
              key: ValueKey(i),
              offstage: !visible && i != widget.index,
              child: layer,
            ),
          );
        }
        return Stack(fit: StackFit.expand, children: layers);
      },
    );
  }
}
