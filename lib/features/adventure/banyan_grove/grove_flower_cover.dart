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
            children: [
              if (mechanic == StationMechanic.floweringArch)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ArchBranches(progress, artHeight),
                  ),
                ),
              spray(left, false),
              spray(right, true),
            ],
          ),
        );
      },
    );
  }
}

/// Flexible stems join the side canopy to the moving foliage sprays.
class _ArchBranches extends CustomPainter {
  const _ArchBranches(this.progress, this.artHeight);

  final double progress;
  final double artHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final bark = Paint()
      ..color = const Color(0xff4e4828)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    final light = Paint()
      ..color = const Color(0xff7c7847)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;
    for (final right in [false, true]) {
      final direction = right ? -1.0 : 1.0;
      final rootX = right ? size.width + 5 : -5.0;
      final end = Offset(
        size.width * (right ? 0.64 + 0.37 * progress : 0.36 - 0.37 * progress),
        size.height * (0.14 + 0.07 * progress) +
            artHeight * (right ? 0.43 : 0.32),
      );
      final rootY = size.height * (right ? 0.12 : 0.05);
      final limb = Path()
        ..moveTo(rootX, rootY)
        ..cubicTo(
          rootX + direction * size.width * 0.10,
          rootY - 7,
          end.dx - direction * size.width * 0.09,
          end.dy + 9,
          end.dx,
          end.dy,
        );
      canvas.drawPath(limb, bark);
      canvas.drawPath(limb.shift(const Offset(0, -1)), light);
    }
  }

  @override
  bool shouldRepaint(_ArchBranches oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.artHeight != artHeight;
}
