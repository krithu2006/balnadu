import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// App-wide, non-dismissible overlay used while an enabled quiet-hours range
/// is active. It deliberately has no action that can reveal app content.
class QuietHoursBlocker extends StatelessWidget {
  const QuietHoursBlocker({super.key});

  @override
  Widget build(BuildContext context) {
    final parent = Get.find<ParentService>();
    final end = TimeOfDay(
      hour: parent.quietHoursEnd.value ~/ 60,
      minute: parent.quietHoursEnd.value % 60,
    );
    final endLabel = MaterialLocalizations.of(context).formatTimeOfDay(end);

    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.cream.withValues(alpha: AppColors.isDark ? .96 : .93),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: GlassSurface.overlay(
                borderRadius: BorderRadius.circular(28),
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.nightlight_round,
                      size: 52,
                      color: AppColors.goldText,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'quiet_hours_paused_title'.tr,
                      textAlign: TextAlign.center,
                      style: AppFonts.display(
                        Get.locale,
                        base: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'quiet_hours_paused_until'.trParams({'time': endLabel}),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 16),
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
