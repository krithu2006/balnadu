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
      child: ClipPath(
        clipper: _TornEdgeClipper(),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFDF3DD),
                Color(0xFFF7E7C6),
                Color(0xFFF1DBB0),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.maroon.withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Faint lotus watermark behind the quote.
              Positioned(
                right: -8,
                bottom: -12,
                child: Opacity(
                  opacity: 0.10,
                  child: LotusIcon(size: 92, color: AppColors.maroon),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LotusIcon(size: 20, color: AppColors.saffronDeep),
                      const SizedBox(width: 9),
                      Text(
                        'daily_moral'.tr,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: AppColors.saffronDeep,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'daily_quote'.tr,
                    style: AppFonts.quote(
                      locale,
                      base: TextStyle(
                        fontSize: 16,
                        height: 1.65,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink.withValues(alpha: 0.88),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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
      path.quadraticBezierTo(
        (x + next) / 2,
        up ? 0 : tear * 1.7,
        next,
        tear,
      );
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
