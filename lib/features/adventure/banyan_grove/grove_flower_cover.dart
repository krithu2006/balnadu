import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'grove_content.dart';

const _flora = 'assets/adventure/banyan_grove/';

/// The vegetation is a foreground layer. Its rooted edges pivot while the
/// educational illustration remains stationary beneath the observation opening.
class GroveFlowerCover extends StatelessWidget {
  const GroveFlowerCover({
    super.key,
    required this.mechanic,
    required this.progress,
  });

  final StationMechanic mechanic;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final (left, right) = switch (mechanic) {
      StationMechanic.floweringBush => ('jasmine', 'hibiscus'),
      StationMechanic.floweringBranches => ('hibiscus', 'jasmine'),
      StationMechanic.wildflowerVerge => ('wildflowers', 'jasmine'),
      StationMechanic.lotusWater => ('lotus', 'lotus'),
      StationMechanic.floweringArch => ('creeper', 'jasmine'),
      StationMechanic.skyWindow => ('creeper', 'wildflowers'),
      _ => throw ArgumentError.value(mechanic, 'mechanic'),
    };
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final height = bounds.maxHeight;
        final artWidth = math.min(width * 0.84, height * 1.23);
        final artHeight = math.min(height * 0.78, artWidth * 0.82);
        final flowerHeight = switch (mechanic) {
          StationMechanic.floweringBranches ||
          StationMechanic.floweringArch => 0.14,
          StationMechanic.lotusWater || StationMechanic.wildflowerVerge => 0.34,
          _ => 0.25,
        };

        Widget spray(String asset, bool isRight) {
          final sign = isRight ? 1.0 : -1.0;
          final top = height * flowerHeight;
          final vertical = mechanic.verticalDrag;
          final hanging =
              mechanic == StationMechanic.floweringArch ||
              mechanic == StationMechanic.floweringBranches ||
              mechanic == StationMechanic.skyWindow;
          final offset = Offset(
            width * progress * sign * (vertical ? 0.13 : 0.37),
            height * progress * (vertical ? (hanging ? -0.51 : 0.35) : 0.07),
          );
          return Positioned(
            top: top + (isRight ? artHeight * 0.12 : 0),
            left: width * (isRight ? 0.64 : 0.36) - artWidth / 2,
            width: artWidth,
            height: artHeight,
            child: Transform.translate(
              offset: offset,
              child: Transform.rotate(
                angle: progress * sign * (hanging ? -0.25 : 0.14),
                alignment: hanging ? Alignment(sign, -1) : Alignment(sign, 1),
                child: Image.asset(
                  '${_flora}flora_$asset.webp',
                  cacheWidth: 512,
                  fit: BoxFit.contain,
                  alignment: hanging
                      ? Alignment.topCenter
                      : Alignment.bottomCenter,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          );
        }

        return ClipRect(
          child: Stack(
            key: const ValueKey('flower-discovery-cover'),
            clipBehavior: Clip.none,
            children: [spray(left, false), spray(right, true)],
          ),
        );
      },
    );
  }
}
