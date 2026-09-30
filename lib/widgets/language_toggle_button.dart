import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// The app-wide compact language picker.
///
/// This deliberately owns only the presentation. Locale persistence,
/// application-wide rebuilding and the parent language lock remain in the
/// existing [LanguageService] and [ParentService].
class LanguageToggleButton extends StatelessWidget {
  /// Optional key for the actual popup trigger. Useful where a screen already
  /// exposes a stable integration-test key for its language control.
  final Key? popupKey;

  const LanguageToggleButton({super.key, this.popupKey});

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LanguageService>();
    final parent = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>()
        : null;

    return Obx(() {
      final current = language.currentLocale.value;
      final locked = parent?.languageLocked.value ?? false;

      return LanguageSelectorMenu(
        popupKey: popupKey,
        current: current,
        locked: locked,
        onSelected: language.setLanguage,
        child: Semantics(
          button: !locked,
          enabled: !locked,
          label: 'Language: ${LanguageService.labels[current.languageCode]}',
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(24),
            fill: _glassFill(),
            border: _accentBorder(strong: true),
            boxShadow: _accentGlow(),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.palette.glassGlow.withValues(
                      alpha: AppColors.isDark ? .08 : .13,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    locked ? Icons.lock_rounded : Icons.translate_rounded,
                    size: 17,
                    color: AppColors.goldText,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    current.languageCode.toUpperCase(),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// Shared popup presentation for language controls with different triggers.
class LanguageSelectorMenu extends StatelessWidget {
  final Key? popupKey;
  final Locale current;
  final bool locked;
  final ValueChanged<Locale> onSelected;
  final Widget child;

  const LanguageSelectorMenu({
    super.key,
    required this.current,
    required this.locked,
    required this.onSelected,
    required this.child,
    this.popupKey,
  });

  @override
  Widget build(BuildContext context) => PopupMenuButton<Locale>(
    key: popupKey,
    tooltip: 'Language',
    enabled: !locked,
    position: PopupMenuPosition.under,
    offset: const Offset(0, 6),
    elevation: 0,
    color: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    padding: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    itemBuilder: (context) => [
      PopupMenuItem<Locale>(
        enabled: false,
        padding: EdgeInsets.zero,
        height: 162,
        child: _LanguagePopupPanel(current: current, onSelected: onSelected),
      ),
    ],
    child: child,
  );
}

class _LanguagePopupPanel extends StatelessWidget {
  final Locale current;
  final ValueChanged<Locale> onSelected;

  const _LanguagePopupPanel({required this.current, required this.onSelected});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 184,
    child: GlassSurface.overlay(
      borderRadius: BorderRadius.circular(22),
      fill: _glassFill(strong: true),
      border: _accentBorder(strong: true),
      boxShadow: _accentGlow(strong: true),
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final locale in LanguageService.supported) ...[
            _LanguageMenuRow(
              label: LanguageService.labels[locale.languageCode]!,
              selected: locale.languageCode == current.languageCode,
              onTap: () {
                Navigator.of(context).pop();
                // Finish dismissing the popup route before Get rebuilds the
                // app for the newly selected locale.
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onSelected(locale),
                );
              },
            ),
            if (locale != LanguageService.supported.last)
              const SizedBox(height: 5),
          ],
        ],
      ),
    ),
  );
}

class _LanguageMenuRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageMenuRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 172,
    child: GlassSurface.overlay(
      borderRadius: BorderRadius.circular(14),
      fill: _glassFill(),
      border: _accentBorder(),
      boxShadow: _accentGlow(row: true),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 38,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_rounded,
                      color: AppColors.palette.glassGlow,
                      size: 23,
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

Color _glassFill({bool strong = false}) {
  final surface = AppColors.creamCard;
  final accent = AppColors.palette.glassGlow;
  final tinted = Color.alphaBlend(
    accent.withValues(alpha: AppColors.isDark ? .13 : .075),
    surface,
  );
  // GlassSurface reduces dark-mode alpha further when a real blur is active.
  // Light mode intentionally stays translucent enough to reveal its backdrop.
  return tinted.withValues(
    alpha: strong
        ? (AppColors.isDark ? .82 : .76)
        : (AppColors.isDark ? .70 : .66),
  );
}

Border _accentBorder({bool strong = false}) => Border.all(
  color: AppColors.palette.glassGlow.withValues(
    alpha: AppColors.isDark ? (strong ? .48 : .25) : (strong ? .78 : .52),
  ),
  width: strong ? 1.25 : 1,
);

List<BoxShadow> _accentGlow({bool strong = false, bool row = false}) => [
  BoxShadow(
    color: AppColors.palette.glassGlow.withValues(
      alpha: row
          ? (AppColors.isDark ? .004 : .10)
          : (AppColors.isDark ? (strong ? .018 : .008) : (strong ? .24 : .18)),
    ),
    blurRadius: AppColors.isDark
        ? (row ? 3 : (strong ? 5 : 4))
        : (row ? 8 : (strong ? 22 : 16)),
    spreadRadius: AppColors.isDark ? 0 : (row ? 0 : (strong ? .4 : 0)),
  ),
  ...AppColors.glassShadow,
];
