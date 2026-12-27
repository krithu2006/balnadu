import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/badge_def.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'achievement_reveal.dart';
import 'glass.dart';
import 'medal_badge.dart';

/// Shows the celebratory "Badge Unlocked!" dialog and returns a future that
/// resolves when it's dismissed — callers can await it to sequence multiple
/// unlocks instead of stacking dialogs.
Future<void> showBadgeUnlockedDialog(BadgeDef badge) async {
  final context = Get.context;
  if (context == null || !context.mounted) return;
  final navigator = Navigator.of(context, rootNavigator: true);
  final reduced =
      MediaQuery.maybeOf(context)?.disableAnimations == true ||
      MediaQuery.maybeOf(context)?.accessibleNavigation == true;
  final route = DialogRoute<void>(
    context: context,
    animationStyle: reduced
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 200),
            reverseDuration: Duration(milliseconds: 170),
          ),
    builder: (_) => _BadgeUnlockedDialog(badge: badge),
  );
  final profiles = Get.find<ProfileService>();
  final auth = Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null;
  final worker = everAll(
    [profiles.activeProfileId, if (auth != null) auth.account],
    (_) {
      if (route.isActive) navigator.removeRoute(route);
    },
  );
  try {
    await navigator.push(route);
    await route.completed;
  } finally {
    worker.dispose();
  }
}

class _BadgeUnlockedDialog extends StatelessWidget {
  final BadgeDef badge;

  const _BadgeUnlockedDialog({required this.badge});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassSurface.overlay(
        lens: Lens.menu,
        fill: AppColors.glassFillStrong,
        boxShadow: AppColors.glassShadowLifted,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                namesRoute: true,
                header: true,
                child: Text(
                  'badge_unlocked'.tr,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.saffronText,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              AchievementReveal(
                child: MedalBadge(badge: badge, earned: true, size: 104),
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
                  onPressed: () => Navigator.of(context).maybePop(),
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
