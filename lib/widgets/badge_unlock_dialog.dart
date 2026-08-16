import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/badge_def.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';

/// Shows the celebratory "Badge Unlocked!" dialog and returns a future that
/// resolves when it's dismissed — callers can await it to sequence multiple
/// unlocks instead of stacking dialogs.
Future<void> showBadgeUnlockedDialog(BadgeDef badge) {
  return Get.dialog(_BadgeUnlockedDialog(badge: badge));
}

class _BadgeUnlockedDialog extends StatelessWidget {
  final BadgeDef badge;

  const _BadgeUnlockedDialog({required this.badge});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConfettiOverlay(
        child: Container(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          decoration: BoxDecoration(
            color: AppColors.creamCard,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow.withValues(
                  alpha: AppColors.isDark ? 0.6 : 0.3,
                ),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'badge_unlocked'.tr,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.saffronText,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.elasticOut,
                builder: (context, t, child) =>
                    Transform.scale(scale: t, child: child),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.gold, AppColors.saffronDeep],
                    ),
                  ),
                  child: Icon(badge.icon, size: 52, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                badge.titleKey.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                badge.descriptionKey.tr,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  child: Text('close'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
