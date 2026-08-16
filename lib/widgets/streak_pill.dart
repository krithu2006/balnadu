import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Flame + day count, used on both the Home tab and the Profile header.
class StreakPill extends StatelessWidget {
  final int days;
  final double iconSize;
  final bool homeStyle;

  const StreakPill({
    super.key,
    required this.days,
    this.iconSize = 16,
    this.homeStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    final active = days > 0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: iconSize,
        vertical: iconSize * 0.4,
      ),
      decoration: BoxDecoration(
        color: homeStyle
            ? AppColors.creamCard.withValues(alpha: .86)
            : active
            ? AppColors.brightOrange.withValues(alpha: 0.16)
            : AppColors.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: homeStyle
              ? AppColors.saffronDeep.withValues(alpha: .28)
              : active
              ? AppColors.brightOrange.withValues(alpha: 0.4)
              : AppColors.ink.withValues(alpha: 0.12),
        ),
        boxShadow: homeStyle
            ? [
                BoxShadow(
                  color: AppColors.shadow.withValues(
                    alpha: AppColors.isDark ? 0.32 : 0.1,
                  ),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: iconSize,
            color: active
                ? AppColors.brightOrange
                : AppColors.ink.withValues(alpha: 0.35),
          ),
          SizedBox(width: iconSize * 0.3),
          Text(
            '$days',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: active ? AppColors.maroon : AppColors.inkFaint,
              fontWeight: FontWeight.w800,
              fontSize: iconSize * 0.85,
            ),
          ),
        ],
      ),
    );
  }
}
