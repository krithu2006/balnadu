import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'glass.dart';
import 'spring_press_feedback.dart';

/// Live, profile-scoped previews in the selected reading palette.
class ThemePicker extends StatefulWidget {
  const ThemePicker({
    super.key,
    this.enablePressFeedback = false,
    this.enableHaptics = false,
  });

  /// Settings opts in; existing callers retain their original interactions.
  final bool enablePressFeedback;
  final bool enableHaptics;

  @override
  State<ThemePicker> createState() => _ThemePickerState();
}

class _ThemePickerState extends State<ThemePicker> {
  @override
  Widget build(BuildContext context) {
    final service = Get.find<AppThemeService>();
    return Obx(() {
      final active = service.colorTheme.value;
      final palette = service.activePalette;
      return Theme(
        data: AppTheme.forLocale(Get.locale, palette),
        child: FractionallySizedBox(
          heightFactor: .94,
          child: Material(
            color: palette.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      key: const ValueKey('theme_gallery_scroll'),
                      padding: const EdgeInsets.fromLTRB(16, 80, 16, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'theme_picker_title'.tr,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: palette.primaryText,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns =
                                  (constraints.maxWidth /
                                          (MediaQuery.textScalerOf(
                                                    context,
                                                  ).scale(14) >
                                                  18
                                              ? 300
                                              : 175))
                                      .floor()
                                      .clamp(1, 3);
                              final width =
                                  (constraints.maxWidth - (columns - 1) * 12) /
                                  columns;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  for (final option in AppColorTheme.values)
                                    SizedBox(
                                      width: width,
                                      child: _ThemePreview(
                                        enablePressFeedback:
                                            widget.enablePressFeedback,
                                        option: option,
                                        palette: option.palette(false),
                                        selected: active == option,
                                        onTap: () {
                                          if (widget.enableHaptics &&
                                              service.colorTheme.value !=
                                                  option) {
                                            requestAcceptedSelectionHaptic();
                                          }
                                          service.setColorTheme(option);
                                        },
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 22),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.wb_twilight_rounded,
                              color: palette.primaryAccent,
                            ),
                            title: Text('living_world'.tr),
                            subtitle: Text('living_world_info'.tr),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 12,
                    right: 14,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: LiquidNavigationGlass(
                            borderRadius: BorderRadius.circular(26),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Text(
                              'settings_color_theme'.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: palette.primaryText,
                                    shadows:
                                        LiquidNavigationGlass.foregroundShadows(
                                          context,
                                        ),
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (widget.enablePressFeedback)
                          SpringPressFeedback.builder(
                            builder: (context, states) =>
                                _doneButton(context, states),
                          )
                        else
                          _doneButton(context, null),
                      ],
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

  Widget _doneButton(BuildContext context, WidgetStatesController? states) =>
      LiquidNavigationGlass(
        strength: .72,
        child: TextButton(
          key: const ValueKey('theme_picker_done'),
          statesController: states,
          style: TextButton.styleFrom(
            minimumSize: const Size(64, 48),
            foregroundColor: AppColors.ink,
          ),
          onPressed: () {
            if (widget.enableHaptics) requestAcceptedLightHaptic();
            Navigator.of(context).pop();
          },
          child: Text(
            'theme_picker_done'.tr,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              shadows: LiquidNavigationGlass.foregroundShadows(context),
            ),
          ),
        ),
      );
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({
    required this.option,
    required this.palette,
    required this.selected,
    required this.onTap,
    this.enablePressFeedback = false,
  });

  final AppColorTheme option;
  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;
  final bool enablePressFeedback;

  @override
  Widget build(BuildContext context) => enablePressFeedback
      ? SpringPressFeedback.builder(
          builder: (context, states) => _preview(context, states),
        )
      : _preview(context, null);

  Widget _preview(BuildContext context, WidgetStatesController? states) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Semantics(
      key: ValueKey('color_theme_${option.name}'),
      label: '${option.label}, ${option.moodKey.tr}',
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          key: ValueKey('theme_preview_${option.name}'),
          color: p.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: selected
                  ? p.primaryAccent
                  : p.secondaryText.withValues(alpha: .3),
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            statesController: states,
            onTap: onTap,
            excludeFromSemantics: true,
            splashColor: p.primaryAccent.withValues(alpha: .12),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          option.label,
                          style: text.titleMedium?.copyWith(
                            color: p.primaryText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: selected ? p.primaryAccent : p.secondaryText,
                        size: 26,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        option.moodKey.tr,
                        style: text.bodyMedium?.copyWith(
                          color: p.secondaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Material(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          children: [
                            Image.asset(
                              'assets/adventure/world/gardenSun.webp',
                              height: 72,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              cacheWidth: 450,
                              excludeFromSemantics: true,
                            ),
                            if (selected &&
                                MediaQuery.textScalerOf(context).scale(14) <=
                                    18)
                              Positioned(
                                right: 6,
                                bottom: 5,
                                child: Container(
                                  key: const ValueKey('theme_selected_badge'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.primaryAccent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'theme_selected'.tr,
                                    style: text.labelSmall?.copyWith(
                                      color: p.onButton,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              top: 9,
                              left: 8,
                              child: GlassSurface(
                                blurSigma: 12,
                                fill: p.background.withValues(alpha: .52),
                                borderRadius: BorderRadius.circular(20),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                boxShadow: const [],
                                child: Icon(
                                  Icons.auto_stories_rounded,
                                  color: p.primaryAccent,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(9),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'theme_preview_story'.tr,
                                style: text.titleSmall?.copyWith(
                                  color: p.primaryText,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: p.buttonFill,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    'read'.tr,
                                    style: text.labelMedium?.copyWith(
                                      color: p.onButton,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
