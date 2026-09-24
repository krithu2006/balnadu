import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';
import 'decorations.dart';

/// The Daily Moral, styled as an aged wisdom scroll: torn top and bottom
/// edges, warm parchment fill, a lotus mark, and the quote in italic serif.
/// Sits at a slight angle so it reads as a card laid on the page.
class DailyQuoteCard extends StatelessWidget {
  const DailyQuoteCard({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;

    return Transform.rotate(
      angle: -0.012, // barely off-square — enough to feel hand-placed
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(
                alpha: AppColors.isDark ? 0.20 : 0.18,
              ),
              blurRadius: AppColors.isDark ? 13 : 20,
              offset: Offset(0, AppColors.isDark ? 5 : 9),
            ),
            BoxShadow(
              color: AppColors.gold.withValues(
                alpha: AppColors.isDark ? .02 : .13,
              ),
              blurRadius: AppColors.isDark ? 3 : 4,
              spreadRadius: AppColors.isDark ? 0 : 1,
            ),
          ],
        ),
        child: ClipPath(
          clipper: _TornEdgeClipper(),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 27, 22, 29),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppColors.isDark
                      ? [
                          UiPigments.quoteDarkTop.withValues(alpha: .54),
                          UiPigments.quoteDarkMiddle.withValues(alpha: .48),
                          UiPigments.quoteDarkBottom.withValues(alpha: .44),
                        ]
                      : [
                          UiPigments.quoteLightTop.withValues(alpha: .54),
                          UiPigments.quoteLightMiddle.withValues(alpha: .48),
                          UiPigments.quoteLightBottom.withValues(alpha: .44),
                        ],
                ),
                border: Border.all(color: AppColors.glassBorder, width: 1),
              ),
              child: CustomPaint(
                painter: const _MoralParchmentPainter(),
                child: Stack(
                  children: [
                    Positioned(
                      right: -10,
                      bottom: -14,
                      child: Opacity(
                        opacity: 0.09,
                        child: LotusIcon(size: 104, color: AppColors.maroon),
                      ),
                    ),
                    Positioned(
                      right: 3,
                      top: 2,
                      child: Text(
                        '“',
                        style: AppFonts.quote(
                          locale,
                          base: TextStyle(
                            fontSize: 54,
                            height: .8,
                            fontWeight: FontWeight.w800,
                            color: AppColors.maroon.withValues(alpha: .12),
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(child: _MoralRule()),
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.creamCard.withValues(
                                  alpha: .72,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.saffronDeep.withValues(
                                    alpha: .28,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  LotusIcon(
                                    size: 18,
                                    color: AppColors.saffronDeep,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'daily_moral'.tr,
                                    style: AppFonts.display(
                                      locale,
                                      base: TextStyle(
                                        color: AppColors.maroon,
                                        fontSize: 13,
                                        letterSpacing: .8,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Expanded(child: _MoralRule(reverse: true)),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'daily_quote'.tr,
                            style: AppFonts.quote(
                              locale,
                              base: TextStyle(
                                fontSize: 16.5,
                                height: 1.58,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink.withValues(alpha: 0.91),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoralRule extends StatelessWidget {
  final bool reverse;

  const _MoralRule({this.reverse = false});

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.saffronDeep.withValues(alpha: reverse ? .35 : 0),
      AppColors.saffronDeep.withValues(alpha: reverse ? 0 : .35),
    ];
    return Container(
      height: 1,
      decoration: BoxDecoration(gradient: LinearGradient(colors: colors)),
    );
  }
}

class _MoralParchmentPainter extends CustomPainter {
  const _MoralParchmentPainter();

  double _grain(int seed) => ((seed * 37 + 17) % 101) / 101;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 54; i++) {
      paint.color = (i.isEven ? AppColors.maroon : AppColors.saffronDeep)
          .withValues(alpha: .018);
      canvas.drawCircle(
        Offset(_grain(i * 3) * size.width, _grain(i * 5 + 2) * size.height),
        .6 + _grain(i * 7) * 1.15,
        paint,
      );
    }
    paint
      ..color = AppColors.maroon.withValues(alpha: .08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(9, 12, size.width - 9, size.height - 12),
        const Radius.circular(13),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gives the scroll softly torn top and bottom edges.
class _TornEdgeClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const tear = 9.0;
    final path = Path()..moveTo(0, tear);

    // Top edge: gentle irregular waves.
    var x = 0.0;
    var up = true;
    while (x < size.width) {
      final next = (x + 26).clamp(0.0, size.width);
      path.quadraticBezierTo((x + next) / 2, up ? 0 : tear * 1.7, next, tear);
      up = !up;
      x = next;
    }

    path.lineTo(size.width, size.height - tear);

    // Bottom edge, mirrored.
    x = size.width;
    up = true;
    while (x > 0) {
      final next = (x - 26).clamp(0.0, size.width);
      path.quadraticBezierTo(
        (x + next) / 2,
        up ? size.height : size.height - tear * 1.7,
        next,
        size.height - tear,
      );
      up = !up;
      x = next;
    }

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
