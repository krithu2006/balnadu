import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grove_atmosphere.dart';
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
    this.regionCounts = const <String, (int, int)>{},
    this.totalDiscovered = 0,
    this.totalPlayable = 24,
    this.onOpenAlbum,
  });

  final Set<String> activeIds;
  final String language;
  final Animation<double> ambient;
  final bool reducedMotion;
  final ValueChanged<String> onSelect;
  final Map<String, (int done, int total)> regionCounts;
  final int totalDiscovered;
  final int totalPlayable;
  final VoidCallback? onOpenAlbum;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth > 660;
      final columns = wide ? 3 : 2;
      final width = bounds.maxWidth;
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final height = math.max(bounds.maxHeight, (wide ? 270 : 410) * scale);
      final labelWidth = wide
          ? math.min(206.0, (width - 42) / columns)
          : math.min(176.0, (width - 34) / columns);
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
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xff1e4931)),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0x3a15311f), Color(0xa6203323)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              // Soft curving valley trail visually connecting all 6 regions
              IgnorePointer(
                child: CustomPaint(
                  painter: _RegionValleyPathPainter(wide: wide),
                ),
              ),
              // Live overall progress strip & natural Discovery Album shortcut
              Positioned(
                top: 10,
                left: 14,
                right: 14,
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xb8102d1e),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: groveGoldBright.withValues(alpha: 0.56),
                          ),
                        ),
                        child: Text(
                          groveText((
                            '$totalDiscovered / $totalPlayable discovered',
                            '$totalDiscovered / $totalPlayable ನೋಡಲಾಗಿದೆ',
                            '$totalDiscovered / $totalPlayable खोजे गए',
                          ), language),
                          style: const TextStyle(
                            color: groveGoldBright,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (onOpenAlbum != null)
                        GroveButton(
                          key: const ValueKey('grove-region-open-album'),
                          compact: true,
                          leading: Icons.auto_stories_outlined,
                          label: groveText(banyanAlbumTitle, language),
                          onPressed: onOpenAlbum,
                        ),
                    ],
                  ),
                ),
              ),
              for (var i = 0; i < groveRegionIds.length; i++)
                if (activeIds.contains(groveRegionIds[i]))
                  Align(
                    alignment: Alignment(
                      wide
                          ? [-0.84, 0.0, 0.84][i % columns]
                          : (i.isEven ? -0.92 : 0.92),
                      wide
                          ? (i < 3 ? 0.62 : -0.34)
                          : [0.74, 0.14, -0.44][i ~/ columns] +
                                (i.isEven ? 0.06 : -0.06),
                    ),
                    child: SizedBox(
                      width: labelWidth,
                      child: Builder(
                        builder: (_) {
                          final id = groveRegionIds[i];
                          final c = regionCounts[id];
                          final suffix = c == null ? '' : ' · ${c.$1}/${c.$2}';
                          return GroveButton(
                            key: ValueKey('grove-region-$id'),
                            label:
                                '${groveText(groveRegionNames[i], language)}$suffix',
                            primary: candidate == id,
                            compact: true,
                            leading: c != null && c.$1 >= c.$2 && c.$2 > 0
                                ? Icons.check_circle_outline_rounded
                                : Icons.place_outlined,
                            onPressed: () => onSelect(id),
                          );
                        },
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

class _RegionValleyPathPainter extends CustomPainter {
  const _RegionValleyPathPainter({required this.wide});
  final bool wide;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = wide
        ? const [
            Offset(0.14, 0.78),
            Offset(0.50, 0.78),
            Offset(0.86, 0.78),
            Offset(0.86, 0.34),
            Offset(0.50, 0.34),
            Offset(0.14, 0.34),
          ]
        : const [
            Offset(0.24, 0.86),
            Offset(0.76, 0.80),
            Offset(0.24, 0.58),
            Offset(0.76, 0.52),
            Offset(0.24, 0.32),
            Offset(0.76, 0.26),
          ];
    final path = Path()..moveTo(pts.first.dx * size.width, pts.first.dy * size.height);
    for (var i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final cur = pts[i];
      final mid = Offset(
        (prev.dx + cur.dx) * 0.5 * size.width,
        (prev.dy + cur.dy) * 0.5 * size.height + (i.isEven ? -14 : 14),
      );
      path.quadraticBezierTo(
        mid.dx,
        mid.dy,
        cur.dx * size.width,
        cur.dy * size.height,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x4a0c2015)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x88f4d28b)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RegionValleyPathPainter old) => old.wide != wide;
}
