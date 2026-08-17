import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';

/// Language picker. With three languages a plain toggle gets ambiguous, so
/// this shows the current language and opens a menu with all options.
///
/// When a parent locks the language from the Family Dashboard, this becomes
/// a non-interactive label with a small padlock.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();
    final parentService = Get.find<ParentService>();

    return Obx(() {
      final current = languageService.currentLocale.value;

      if (parentService.languageLocked.value) {
        return _LockedLabel(label: languageService.currentLabel);
      }

      return PopupMenuButton<Locale>(
        onSelected: languageService.setLanguage,
        tooltip: 'Language',
        position: PopupMenuPosition.under,
        color: AppColors.creamCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.saffron.withValues(alpha: 0.4)),
        ),
        itemBuilder: (context) => [
          for (final locale in LanguageService.supported)
            PopupMenuItem<Locale>(
              value: locale,
              child: Row(
                children: [
                  Icon(
                    locale.languageCode == current.languageCode
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 18,
                    color: locale.languageCode == current.languageCode
                        ? AppColors.softGreenDeep
                        : AppColors.ink.withValues(alpha: 0.3),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    LanguageService.labels[locale.languageCode]!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.saffron.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.saffron.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.translate_rounded,
                size: 19,
                color: AppColors.saffronDeep,
              ),
              const SizedBox(width: 6),
              Text(
                languageService.currentLabel,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.maroon,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 20,
                color: AppColors.maroon,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _LockedLabel extends StatelessWidget {
  final String label;

  const _LockedLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_rounded, size: 15, color: AppColors.inkFaint),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
