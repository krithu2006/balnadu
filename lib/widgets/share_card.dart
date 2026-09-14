import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/badge_def.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';
import 'medal_badge.dart';

/// The graphic that gets rendered to PNG and handed to the share sheet.
///
/// Built as a standalone 1080x1350 (4:5) design rather than a screenshot of
/// the results screen, so it reads well in a feed. Sizes are absolute rather
/// than responsive because it always renders off-screen at a fixed size.
class ShareCard extends StatelessWidget {
  static const double width = 1080;
  static const double height = 1350;

  final String childName;
  final String storyTitle;
  final int score;
  final int total;
  final int stars;
  final BadgeDef? badge;

  const ShareCard({
    super.key,
    required this.childName,
    required this.storyTitle,
    required this.score,
    required this.total,
    required this.stars,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;

    return SizedBox(
      width: width,
      height: height,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              UiPigments.sharePaper,
              UiPigments.shareGold,
              UiPigments.shareAmber,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Corner lotus watermarks, echoing the Home background.
            Positioned(
              top: -60,
              right: -60,
              child: Opacity(
                opacity: 0.18,
                child: LotusIcon(
                  size: 340,
                  color: AppPalette.light.saffronDeep,
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -70,
              child: Opacity(
                opacity: 0.14,
                child: LotusIcon(size: 300, color: AppPalette.light.maroon),
              ),
            ),
            // Decorative inner frame.
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(44),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(48),
                    border: Border.all(
                      color: AppPalette.light.maroon.withValues(alpha: 0.35),
                      width: 5,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(96, 72, 96, 72),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/logo/app_logo_adaptive.png',
                          width: 78,
                          height: 78,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Flexible(
                        child: Text(
                          'Balnadu',
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.display(
                            locale,
                            base: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: AppPalette.light.maroonDeep,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'share_card_heading'.tr.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: AppFonts.display(
                      locale,
                      base: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.light.saffronDeep,
                        letterSpacing: 6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    childName,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.display(
                      locale,
                      base: TextStyle(
                        fontSize: 84,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.light.maroonDeep,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  Text(
                    storyTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.body(
                      locale,
                      base: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: AppPalette.light.ink.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                  const SizedBox(height: 52),
                  // Score medallion.
                  Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppPalette.light.gold,
                          AppPalette.light.saffronDeep,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.light.saffronDeep.withValues(
                            alpha: 0.45,
                          ),
                          blurRadius: 50,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$score',
                          style: AppFonts.display(
                            locale,
                            base: const TextStyle(
                              fontSize: 132,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                        ),
                        Text(
                          '/ $total',
                          style: AppFonts.display(
                            locale,
                            base: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.9),
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          i < stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 86,
                          color: i < stars
                              ? AppPalette.light.gold
                              : AppPalette.light.maroon.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(height: 34),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 34,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(60),
                        border: Border.all(
                          color: AppPalette.light.saffronDeep.withValues(
                            alpha: 0.5,
                          ),
                          width: 3,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MedalBadge(badge: badge!, earned: true, size: 62),
                          const SizedBox(width: 16),
                          // Flexible so a long badge title — Hindi and Kannada
                          // run noticeably longer than English — ellipsises
                          // instead of overflowing the pill.
                          Flexible(
                            child: Text(
                              badge!.titleKey.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.display(
                                locale,
                                base: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.light.maroon,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LotusIcon(size: 40, color: AppPalette.light.maroon),
                      const SizedBox(width: 16),
                      Text(
                        'Balnadu',
                        style: AppFonts.display(
                          locale,
                          base: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.light.maroon,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
