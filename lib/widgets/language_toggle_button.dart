import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'glass.dart';
import 'home_utility_menu_route.dart';
import 'reading_options_sheet.dart';
import 'spring_press_feedback.dart';

/// The reader's sheet presentation uses the existing locale service and lock.
Future<void> showLanguageSheet(BuildContext context) async {
  final language = Get.find<LanguageService>();
  bool locked() =>
      Get.isRegistered<ParentService>() &&
      Get.find<ParentService>().languageLocked.value;
  if (locked()) return;
  var choosing = false;
  final selected = await showReadingOptionsSheet<Locale>(
    context,
    builder: (sheetContext) => Obx(
      () => ReadingOptionsSheet(
        sheetKey: const ValueKey('language_glass_sheet'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'settings_language'.tr,
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final locale in LanguageService.supported)
              Semantics(
                selected:
                    locale.languageCode ==
                    language.currentLocale.value.languageCode,
                child: SpringPressFeedback(
                  enabled: !locked(),
                  child: ListTile(
                    key: ValueKey('language_sheet_${locale.languageCode}'),
                    enabled: !locked(),
                    title: Text(LanguageService.labels[locale.languageCode]!),
                    trailing:
                        locale.languageCode ==
                            language.currentLocale.value.languageCode
                        ? Icon(Icons.check_rounded, color: AppColors.goldText)
                        : null,
                    onTap: () {
                      if (choosing || locked()) return;
                      choosing = true;
                      Navigator.pop(sheetContext, locale);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  if (selected != null &&
      !locked() &&
      selected != language.currentLocale.value) {
    requestAcceptedSelectionHaptic();
    language.setLanguage(selected);
  }
}

/// The app-wide compact language picker.
///
/// This deliberately owns only the presentation. Locale persistence,
/// application-wide rebuilding and the parent language lock remain in the
/// existing [LanguageService] and [ParentService].
class LanguageToggleButton extends StatelessWidget {
  /// Optional key for the actual popup trigger. Useful where a screen already
  /// exposes a stable integration-test key for its language control.
  final Key? popupKey;
  final bool plain;
  final bool circular;
  final bool optical;
  final Widget? child;
  final bool enablePressFeedback;
  final bool enableHaptics;

  const LanguageToggleButton({
    super.key,
    this.popupKey,
    this.plain = false,
    this.circular = false,
    this.optical = false,
    this.child,
    this.enablePressFeedback = true,
    this.enableHaptics = false,
  });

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
        enablePressFeedback: enablePressFeedback,
        enableHaptics: enableHaptics,
        popupKey: popupKey,
        current: current,
        locked: locked,
        onSelected: enableHaptics
            ? (locale) {
                if (parent?.languageLocked.value ?? false) return;
                if (!LanguageService.supported.contains(locale)) return;
                if (language.currentLocale.value != locale) {
                  requestAcceptedSelectionHaptic();
                }
                language.setLanguage(locale);
              }
            : language.setLanguage,
        child: Semantics(
          button: !locked,
          enabled: !locked,
          label: 'Language: ${LanguageService.labels[current.languageCode]}',
          child:
              child ??
              (circular
                  ? GlassSurface(
                      lens: Lens.control,
                      blurSigma: ClearNavigation.of(context) ? 4 : 18,
                      sheen: !ClearNavigation.of(context),
                      borderRadius: BorderRadius.circular(25),
                      fill: AppColors.creamCard.withValues(
                        alpha: ClearNavigation.of(context)
                            ? .055
                            : AppColors.isDark
                            ? .20
                            : .14,
                      ),
                      border: Border.all(
                        color: AppColors.inkSoft.withValues(
                          alpha: AppColors.isDark ? .26 : .22,
                        ),
                        width: .8,
                      ),
                      boxShadow: const [],
                      child: SizedBox.square(
                        dimension: 50,
                        child: optical && !locked
                            ? Center(
                                child: Text(
                                  current.languageCode.toUpperCase(),
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    shadows:
                                        LiquidNavigationGlass.foregroundShadows(
                                          context,
                                        ),
                                  ),
                                ),
                              )
                            : Icon(
                                locked
                                    ? Icons.lock_rounded
                                    : Icons.translate_rounded,
                                color: AppColors.ink,
                              ),
                      ),
                    )
                  : plain
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            locked
                                ? Icons.lock_rounded
                                : Icons.translate_rounded,
                            color: AppColors.ink,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            current.languageCode.toUpperCase(),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Icon(Icons.expand_more_rounded),
                        ],
                      ),
                    )
                  : GlassSurface.chrome(
                      lens: optical ? Lens.search : Lens.control,
                      borderRadius: BorderRadius.circular(24),
                      fill: optical
                          ? Theme.of(context).colorScheme.surface
                          : _glassFill(),
                      border: _accentBorder(strong: true),
                      boxShadow: optical ? const [] : _accentGlow(),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: optical
                            ? null
                            : BoxDecoration(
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
                              locked
                                  ? Icons.lock_rounded
                                  : Icons.translate_rounded,
                              size: 17,
                              color: AppColors.goldText,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              current.languageCode.toUpperCase(),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: .25,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    )),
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
  final bool enablePressFeedback;
  final bool enableHaptics;

  const LanguageSelectorMenu({
    super.key,
    required this.current,
    required this.locked,
    required this.onSelected,
    required this.child,
    this.popupKey,
    this.enablePressFeedback = true,
    this.enableHaptics = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Language',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: popupKey,
          enableFeedback: !enableHaptics,
          borderRadius: BorderRadius.circular(22),
          onTap: locked
              ? null
              : () async {
                  if (enableHaptics) requestAcceptedLightHaptic();
                  final locale = await showAnchoredPanel<Locale>(
                    origin: context,
                    placement: PanelPlacement.language,
                    barrierColor: Colors.transparent,
                    builder: (_) => _LanguagePopupPanel(
                      current: current,
                      enablePressFeedback: enablePressFeedback,
                    ),
                  );
                  if (locale != null && context.mounted) onSelected(locale);
                },
          child: enablePressFeedback
              ? SpringPressFeedback(enabled: !locked, child: child)
              : child,
        ),
      ),
    );
  }
}

class _LanguagePopupPanel extends StatelessWidget {
  final Locale current;

  final bool enablePressFeedback;

  const _LanguagePopupPanel({
    required this.current,

    this.enablePressFeedback = true,
  });

  @override
  Widget build(BuildContext context) => AnchoredPanel(
    surface: (radius) => GlassSurface.overlay(
      lens: Lens.menu,
      borderRadius: radius,
      fill: _glassFill(strong: true),
      border: _accentBorder(strong: true),
      boxShadow: _accentGlow(strong: true),
      child: const SizedBox.expand(),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final locale in LanguageService.supported) ...[
                _LanguageMenuRow(
                  key: enablePressFeedback
                      ? ValueKey('language_menu_${locale.languageCode}')
                      : null,
                  enablePressFeedback: enablePressFeedback,
                  label: LanguageService.labels[locale.languageCode]!,
                  selected: locale.languageCode == current.languageCode,
                  onTap: () => Navigator.of(context).pop(locale),
                ),
                if (locale != LanguageService.supported.last)
                  const SizedBox(height: 5),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _LanguageMenuRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enablePressFeedback;

  const _LanguageMenuRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.enablePressFeedback = true,
  });

  @override
  Widget build(BuildContext context) => enablePressFeedback
      ? SpringPressFeedback.builder(
          builder: (context, states) => _row(context, states),
        )
      : _row(context, null);

  Widget _row(BuildContext context, WidgetStatesController? states) => SizedBox(
    width: 172,
    child: GlassSurface.overlay(
      lens: Lens.button,
      borderRadius: BorderRadius.circular(14),
      fill: _glassFill(),
      border: _accentBorder(),
      boxShadow: _accentGlow(row: true),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          statesController: states,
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

Color _glassFill({bool strong = false}) => strong
    ? AppColors.creamCard.withValues(alpha: .96)
    : AppColors.glassFillStrong;

Border _accentBorder({bool strong = false}) =>
    Border.all(color: AppColors.goldText.withValues(alpha: strong ? .24 : .14));

List<BoxShadow> _accentGlow({bool strong = false, bool row = false}) => row
    ? const []
    : strong
    ? AppColors.glassShadowLifted
    : AppColors.glassShadow;
