import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Decorative illustrations share one ink treatment derived from the live theme.
enum TraditionalOrnament {
  library('manuscript_vine', Alignment(.88, -.66), .72, .31),
  explore('manuscript_vine', Alignment(.92, -.3), .55, .24),
  story('carved_arch', Alignment.topCenter, .92, .32),
  family('manuscript_vine', Alignment(-.88, .82), .64, .25),
  progress('carved_arch', Alignment(.87, -.67), .64, .23),
  reading('manuscript_vine', Alignment(-.94, .93), .34, .13),
  quiz('lotus_study', Alignment(.88, .81), .64, .28),
  milestone('lotus_study', Alignment(-.88, -.62), .73, .29),
  utility('manuscript_vine', Alignment(.92, .78), .39, .18);

  const TraditionalOrnament(
    this.asset,
    this.alignment,
    this.relativeSize,
    this.opacity,
  );

  final String asset;
  final Alignment alignment;
  final double relativeSize;
  final double opacity;
}

class TraditionalPageOrnament extends StatelessWidget {
  const TraditionalPageOrnament(this.variant, {super.key});

  final TraditionalOrnament variant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ink = Color.lerp(colors.tertiary, colors.onSurface, .5)!;
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = math.min(
              constraints.biggest.shortestSide * variant.relativeSize,
              350.0,
            );
            return Align(
              alignment: variant.alignment,
              child: SizedBox.square(
                dimension: side,
                child: Image.asset(
                  'assets/images/page_ornaments/${variant.asset}.webp',
                  fit: BoxFit.contain,
                  cacheWidth: 520,
                  color: ink.withValues(alpha: variant.opacity),
                  colorBlendMode: BlendMode.srcIn,
                  excludeFromSemantics: true,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
