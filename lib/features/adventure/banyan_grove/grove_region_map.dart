import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grove_butterfly.dart';
import 'grove_content.dart';
import 'grove_regions.dart';
import 'grove_widgets.dart';

class GroveRegionMap extends StatelessWidget {
  const GroveRegionMap({
    super.key,
    required this.activeIds,
    required this.language,
    required this.ambient,
    required this.reducedMotion,
    required this.onSelect,
  });

  final Set<String> activeIds;
  final String language;
  final Animation<double> ambient;
  final bool reducedMotion;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth > 660;
      final columns = wide ? 3 : 2;
      final width = bounds.maxWidth;
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final height = math.max(bounds.maxHeight, (wide ? 250 : 380) * scale);
      final labelWidth = math.min(200.0, width / columns - 14);
      final candidate = groveRegionIds.firstWhere(activeIds.contains);
      return SingleChildScrollView(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            key: const ValueKey('grove-region-map'),
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/adventure/banyan_grove/region_overview.webp',
                fit: BoxFit.cover,
                cacheWidth: 1200,
                excludeFromSemantics: true,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0x3215311f), Color(0x99203323)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              for (var i = 0; i < groveRegionIds.length; i++)
                if (activeIds.contains(groveRegionIds[i]))
                  Align(
                    alignment: Alignment(
                      wide
                          ? [-0.74, 0.0, 0.74][i % columns]
                          : (i.isEven ? -0.80 : 0.80),
                      wide
                          ? (i < 3 ? 0.57 : -0.48)
                          : [0.70, 0.03, -0.64][i ~/ columns] +
                                (i.isEven ? 0.07 : -0.07),
                    ),
                    child: SizedBox(
                      width: labelWidth,
                      child: GroveButton(
                        key: ValueKey('grove-region-${groveRegionIds[i]}'),
                        label: groveText(groveRegionNames[i], language),
                        primary: candidate == groveRegionIds[i],
                        leading: Icons.place_outlined,
                        onPressed: () => onSelect(groveRegionIds[i]),
                      ),
                    ),
                  ),
              IgnorePointer(
                child: ArticulatedButterfly(
                  anchor: const Offset(0.49, 0.62),
                  flutter: ambient,
                  reducedMotion: reducedMotion,
                  behavior: ButterflyBehavior.guiding,
                  size: 52,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
