import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'grove_config.dart';

/// Hand-crafted procedural botanical flowers, riverbank lotus blossoms, and
/// foreground leafy sprays rendered cleanly at any pixel density (`0 KB` APK
/// bloat, zero licensing risk, 100% Ahimsa-safe — flowers only gently sway
/// when touched and are never plucked or damaged).
class InteractiveFloraLayer extends StatelessWidget {
  const InteractiveFloraLayer({
    super.key,
    required this.specs,
    required this.ambient,
    required this.reducedMotion,
    this.foregroundOnly = false,
    this.occlusionOnly = false,
    this.flowerLabel = 'Garden flower',
    this.foliageLabel = 'Foliage',
    this.onFloraTap,
  });

  final List<GroveFloraSpec> specs;
  final Animation<double> ambient;
  final bool reducedMotion;
  final bool foregroundOnly;
  final bool occlusionOnly;
  final String flowerLabel;
  final String foliageLabel;
  final ValueChanged<GroveFloraSpec>? onFloraTap;

  @override
  Widget build(BuildContext context) {
    final visible = specs.where((s) {
      if (occlusionOnly) return s.occludesButterfly;
      if (foregroundOnly) return s.foreground && !s.occludesButterfly;
      return !s.foreground;
    }).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (_, bounds) => Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          for (final spec in visible)
            Positioned(
              left: (spec.anchor.dx * bounds.maxWidth - 44 * spec.scale)
                  .clamp(
                    -24.0,
                    math.max(-24.0, bounds.maxWidth - 44 * spec.scale),
                  )
                  .toDouble(),
              top: (spec.anchor.dy * bounds.maxHeight - 44 * spec.scale)
                  .clamp(
                    -24.0,
                    math.max(-24.0, bounds.maxHeight - 44 * spec.scale),
                  )
                  .toDouble(),
              child: _SwayingFloraNode(
                spec: spec,
                ambient: ambient,
                reducedMotion: reducedMotion,
                semanticsLabel: spec.isPerch ? flowerLabel : foliageLabel,
                onTap: onFloraTap == null ? null : () => onFloraTap!(spec),
              ),
            ),
        ],
      ),
    );
  }
}

class _SwayingFloraNode extends StatefulWidget {
  const _SwayingFloraNode({
    required this.spec,
    required this.ambient,
    required this.reducedMotion,
    required this.semanticsLabel,
    this.onTap,
  });

  final GroveFloraSpec spec;
  final Animation<double> ambient;
  final bool reducedMotion;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  State<_SwayingFloraNode> createState() => _SwayingFloraNodeState();
}

class _SwayingFloraNodeState extends State<_SwayingFloraNode>
    with TickerProviderStateMixin {
  late final AnimationController _sway = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  void _triggerSway() {
    if (!widget.reducedMotion) {
      const spring = SpringDescription(mass: 1.0, stiffness: 120, damping: 8);
      _sway.animateWith(SpringSimulation(spring, 0.24, 0.0, 2.2));
      if (widget.spec.kind == GroveFloraKind.waterLotus) {
        _ripple.forward(from: 0.0);
      }
    }
    widget.onTap?.call();
  }

  @override
  void didUpdateWidget(covariant _SwayingFloraNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion && !oldWidget.reducedMotion) {
      _sway.stop();
      _sway.value = 0.0;
      _ripple.stop();
      _ripple.value = 0.0;
    }
  }

  @override
  void dispose() {
    _sway.dispose();
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dim = math.max(48.0, 88.0 * widget.spec.scale);
    final art = switch (widget.spec.kind) {
      GroveFloraKind.pinkHibiscus => 'hibiscus',
      GroveFloraKind.whiteJasmine => 'jasmine',
      GroveFloraKind.purpleWildflower => 'wildflowers',
      GroveFloraKind.yellowMarigold => 'wildflowers',
      GroveFloraKind.waterLotus => 'lotus',
      GroveFloraKind.leafySpray => 'creeper',
    };
    final painted = AnimatedBuilder(
      animation: Listenable.merge([widget.ambient, _sway, _ripple]),
      builder: (_, child) {
        final breeze = widget.reducedMotion
            ? 0.0
            : math.sin(
                    widget.ambient.value * math.pi * 2 +
                        widget.spec.anchor.dx * 5.0,
                  ) *
                  0.045;
        final angle = breeze + (widget.reducedMotion ? 0.0 : _sway.value);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (_ripple.value > 0 && _ripple.value < 1)
              CustomPaint(
                size: Size(dim * 1.2, dim * 0.7),
                painter: _WaterRipplePainter(_ripple.value),
              ),
            Transform.rotate(
              alignment: Alignment.bottomCenter,
              angle: angle,
              child: child,
            ),
          ],
        );
      },
      child: Image.asset(
        'assets/adventure/banyan_grove/flora_$art.webp',
        width: dim,
        height: dim,
        cacheWidth: 256,
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => CustomPaint(
          size: Size(dim, dim),
          painter: _BotanicalPainter(widget.spec.kind),
        ),
      ),
    );
    if (widget.onTap == null) {
      return ExcludeSemantics(child: RepaintBoundary(child: painted));
    }
    return RepaintBoundary(
      child: Semantics(
        button: true,
        label: widget.semanticsLabel,
        onTap: _triggerSway,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _triggerSway,
          child: painted,
        ),
      ),
    );
  }
}

class _WaterRipplePainter extends CustomPainter {
  const _WaterRipplePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = (1 - t) * 0.55;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * (1 - t * 0.5)
      ..color = const Color(0xfffff9e2).withValues(alpha: alpha);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.62),
      width: size.width * (0.35 + t * 0.85),
      height: size.height * (0.25 + t * 0.65),
    );
    canvas.drawOval(rect, p);
  }

  @override
  bool shouldRepaint(covariant _WaterRipplePainter old) => old.t != t;
}

class _BotanicalPainter extends CustomPainter {
  const _BotanicalPainter(this.kind);
  final GroveFloraKind kind;

  void _drawLeaf(
    Canvas canvas,
    Offset base,
    double angle,
    double len,
    double wid,
    Color dark,
    Color light,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-wid, -len * 0.45, 0, -len)
      ..quadraticBezierTo(wid, -len * 0.45, 0, 0);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [dark, light],
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ).createShader(Rect.fromLTWH(-wid, -len, wid * 2, len)),
    );
    canvas.drawLine(
      Offset.zero,
      Offset(0, -len * 0.82),
      Paint()
        ..color = light.withValues(alpha: 0.45)
        ..strokeWidth = 1.0,
    );
    canvas.restore();
  }

  void _drawBlossom(
    Canvas canvas,
    Offset center,
    double radius,
    int petals,
    Color outer,
    Color inner,
    Color core,
  ) {
    for (var i = 0; i < petals; i++) {
      final a = (math.pi * 2 / petals) * i - math.pi / 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(a);
      final rect = Rect.fromCenter(
        center: Offset(0, -radius * 0.56),
        width: radius * 0.72,
        height: radius * 1.05,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(colors: [inner, outer]).createShader(rect),
      );
      canvas.restore();
    }
    canvas.drawCircle(center, radius * 0.25, Paint()..color = core);
    canvas.drawCircle(
      center,
      radius * 0.12,
      Paint()..color = const Color(0xfffff8de).withValues(alpha: 0.62),
    );
  }

  void _drawSoftPad(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    Color fill,
  ) {
    final rect = Rect.fromCenter(center: center, width: w, height: h);
    canvas.drawOval(
      rect.shift(const Offset(0, 2.5)),
      Paint()..color = const Color(0x36081a14),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [Color.lerp(fill, const Color(0xff7ca871), 0.30)!, fill],
          center: const Alignment(-0.2, -0.3),
        ).createShader(rect),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.54);
    final base = Offset(size.width / 2, size.height * 0.90);
    final r = size.width * 0.23;

    switch (kind) {
      case GroveFloraKind.pinkHibiscus:
        _drawLeaf(
          canvas,
          base,
          -0.78,
          size.height * 0.50,
          r * 0.58,
          const Color(0xff1e472a),
          const Color(0xff467540),
        );
        _drawLeaf(
          canvas,
          base,
          0.72,
          size.height * 0.48,
          r * 0.58,
          const Color(0xff1e472a),
          const Color(0xff4d7e45),
        );
        _drawLeaf(
          canvas,
          base,
          -0.15,
          size.height * 0.42,
          r * 0.48,
          const Color(0xff235231),
          const Color(0xff59894c),
        );
        _drawBlossom(
          canvas,
          c.translate(-r * 0.10, -r * 0.06),
          r * 0.92,
          5,
          const Color(0xffb5596d),
          const Color(0xfff1c4cb),
          const Color(0xffd9a74c),
        );
        _drawBlossom(
          canvas,
          c.translate(r * 0.62, r * 0.34),
          r * 0.54,
          5,
          const Color(0xffbf6b7e),
          const Color(0xfff4d5db),
          const Color(0xffdbb05e),
        );
      case GroveFloraKind.yellowMarigold:
        _drawLeaf(
          canvas,
          base,
          -0.66,
          size.height * 0.46,
          r * 0.46,
          const Color(0xff214b2b),
          const Color(0xff4f7e42),
        );
        _drawLeaf(
          canvas,
          base,
          0.62,
          size.height * 0.44,
          r * 0.46,
          const Color(0xff214b2b),
          const Color(0xff568547),
        );
        _drawBlossom(
          canvas,
          c.translate(0, -r * 0.04),
          r * 0.86,
          8,
          const Color(0xffc98524),
          const Color(0xfff4d57a),
          const Color(0xff9e5415),
        );
        _drawBlossom(
          canvas,
          c.translate(-r * 0.62, r * 0.30),
          r * 0.50,
          7,
          const Color(0xffd39432),
          const Color(0xfff6e09a),
          const Color(0xffae601c),
        );
      case GroveFloraKind.whiteJasmine:
        _drawLeaf(
          canvas,
          base,
          -0.78,
          size.height * 0.50,
          r * 0.52,
          const Color(0xff1b4328),
          const Color(0xff3e6f3d),
        );
        _drawLeaf(
          canvas,
          base,
          0.72,
          size.height * 0.46,
          r * 0.50,
          const Color(0xff1b4328),
          const Color(0xff477844),
        );
        _drawBlossom(
          canvas,
          c.translate(-r * 0.32, -r * 0.14),
          r * 0.60,
          6,
          const Color(0xffd8d1b8),
          const Color(0xfffbf8ee),
          const Color(0xffd9b452),
        );
        _drawBlossom(
          canvas,
          c.translate(r * 0.38, r * 0.12),
          r * 0.52,
          6,
          const Color(0xffd8d1b8),
          const Color(0xfffbf8ee),
          const Color(0xffd9b452),
        );
        _drawBlossom(
          canvas,
          c.translate(r * 0.04, r * 0.44),
          r * 0.38,
          5,
          const Color(0xffd8d1b8),
          const Color(0xfffbf8ee),
          const Color(0xffd9b452),
        );
      case GroveFloraKind.purpleWildflower:
        _drawLeaf(
          canvas,
          base,
          -0.68,
          size.height * 0.46,
          r * 0.48,
          const Color(0xff1e492e),
          const Color(0xff467644),
        );
        _drawLeaf(
          canvas,
          base,
          0.65,
          size.height * 0.42,
          r * 0.48,
          const Color(0xff1e492e),
          const Color(0xff4c7f48),
        );
        _drawBlossom(
          canvas,
          c.translate(0, -r * 0.16),
          r * 0.70,
          6,
          const Color(0xff775da3),
          const Color(0xffcfc2e8),
          const Color(0xffdaba62),
        );
        _drawBlossom(
          canvas,
          c.translate(r * 0.58, r * 0.24),
          r * 0.48,
          6,
          const Color(0xff896fb4),
          const Color(0xffded4f1),
          const Color(0xffdaba62),
        );
      case GroveFloraKind.waterLotus:
        _drawSoftPad(
          canvas,
          Offset(size.width * 0.35, size.height * 0.65),
          size.width * 0.52,
          size.height * 0.22,
          const Color(0xff2a5d42),
        );
        _drawSoftPad(
          canvas,
          Offset(size.width * 0.65, size.height * 0.67),
          size.width * 0.44,
          size.height * 0.20,
          const Color(0xff356e4e),
        );
        _drawBlossom(
          canvas,
          Offset(size.width * 0.50, size.height * 0.52),
          r * 0.78,
          7,
          const Color(0xffc97a8e),
          const Color(0xfff9e4ea),
          const Color(0xffe0b653),
        );
      case GroveFloraKind.leafySpray:
        _drawLeaf(
          canvas,
          base,
          -0.45,
          size.height * 0.70,
          r * 0.68,
          const Color(0xff183e23),
          const Color(0xff3e733b),
        );
        _drawLeaf(
          canvas,
          base,
          0.25,
          size.height * 0.76,
          r * 0.72,
          const Color(0xff1d4929),
          const Color(0xff4b8243),
        );
        _drawLeaf(
          canvas,
          base,
          0.82,
          size.height * 0.54,
          r * 0.56,
          const Color(0xff21512e),
          const Color(0xff5b914c),
        );
        _drawBlossom(
          canvas,
          Offset(size.width * 0.56, size.height * 0.42),
          r * 0.30,
          5,
          const Color(0xffd8d1b8),
          const Color(0xfffaf6ea),
          const Color(0xffd9b452),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _BotanicalPainter old) => old.kind != kind;
}
