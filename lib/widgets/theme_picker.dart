import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'glass.dart';
import 'spring_press_feedback.dart';
import 'settings_liquid_glass_controls.dart';

/// Theme selection applies immediately; preview brightness is local to the
/// gallery and never writes the child's Light / Dark / System preference.
class ThemePicker extends StatefulWidget {
  const ThemePicker({
    super.key,
    this.enablePressFeedback = false,
    this.enableHaptics = false,
    this.enableLiquidControls = false,
  });

  /// Settings opts in; existing callers retain their original interactions.
  final bool enablePressFeedback;
  final bool enableHaptics;
  final bool enableLiquidControls;

  @override
  State<ThemePicker> createState() => _ThemePickerState();
}

class _ThemePickerState extends State<ThemePicker> {
  late bool _previewDark = Get.find<AppThemeService>().isDark.value;

  @override
  Widget build(BuildContext context) {
    final service = Get.find<AppThemeService>();
    return Obx(() {
      final active = service.colorTheme.value;
      final palette = service.activePalette;
      return Theme(
        data: AppTheme.forLocale(Get.locale, palette),
        child: SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .9,
            width: 760,
            child: GlassSurface.overlay(
              fill: palette.surface.withValues(alpha: .96),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.secondaryText.withValues(alpha: .3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        key: const ValueKey('theme_gallery_scroll'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'theme_picker_title'.tr,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: palette.primaryText,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'theme_preview_hint'.tr,
                              style: TextStyle(color: palette.secondaryText),
                            ),
                            const SizedBox(height: 12),
                            Builder(
                              builder: (_) {
                                final selector = SegmentedButton<bool>(
                                  expandedInsets: widget.enableLiquidControls
                                      ? EdgeInsets.zero
                                      : null,
                                  segments: [
                                    ButtonSegment(
                                      value: false,
                                      icon: const Icon(
                                        Icons.light_mode_outlined,
                                      ),
                                      label: Text('theme_light'.tr),
                                    ),
                                    ButtonSegment(
                                      value: true,
                                      icon: const Icon(
                                        Icons.dark_mode_outlined,
                                      ),
                                      label: Text('theme_dark'.tr),
                                    ),
                                  ],
                                  selected: {_previewDark},
                                  onSelectionChanged: (value) => setState(
                                    () => _previewDark = value.single,
                                  ),
                                  showSelectedIcon: false,
                                  style: ButtonStyle(
                                    side: widget.enableLiquidControls
                                        ? const WidgetStatePropertyAll(
                                            BorderSide.none,
                                          )
                                        : null,
                                    backgroundColor:
                                        WidgetStateProperty.resolveWith(
                                          (states) =>
                                              widget.enableLiquidControls
                                              ? Colors.transparent
                                              : states.contains(
                                                  WidgetState.selected,
                                                )
                                              ? palette.buttonFill
                                              : palette.background,
                                        ),
                                    foregroundColor:
                                        WidgetStateProperty.resolveWith(
                                          (states) =>
                                              states.contains(
                                                WidgetState.selected,
                                              )
                                              ? (widget.enableLiquidControls
                                                    ? palette.secondaryAccent
                                                    : palette.onButton)
                                              : palette.primaryText,
                                        ),
                                  ),
                                );
                                return widget.enableLiquidControls
                                    ? SettingsGlassSegmentedControl(
                                        keyPrefix: 'settings_theme_preview',
                                        labels: [
                                          'theme_light'.tr,
                                          'theme_dark'.tr,
                                        ],
                                        selectedIndex: _previewDark ? 1 : 0,
                                        onSelected: (index) => setState(
                                          () => _previewDark = index == 1,
                                        ),
                                        palette: palette,
                                        inputLayer: selector,
                                      )
                                    : selector;
                              },
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final columns =
                                    constraints.maxWidth >= 560 &&
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(16) <=
                                            21
                                    ? 2
                                    : 1;
                                final width =
                                    (constraints.maxWidth -
                                        (columns - 1) * 16) /
                                    columns;
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 12,
                                  children: [
                                    for (final option in AppColorTheme.values)
                                      SizedBox(
                                        width: width,
                                        child: _ThemePreview(
                                          enablePressFeedback:
                                              widget.enablePressFeedback,
                                          option: option,
                                          palette: option.palette(_previewDark),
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
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
            ),
          ),
        ),
      );
    });
  }

  Widget _doneButton(BuildContext context, WidgetStatesController? states) =>
      ElevatedButton(
        key: const ValueKey('theme_picker_done'),
        statesController: states,
        onPressed: () {
          if (widget.enableHaptics) requestAcceptedLightHaptic();
          Navigator.of(context).pop();
        },
        child: Text('theme_picker_done'.tr),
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
              padding: const EdgeInsets.all(14),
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
                      if (selected)
                        Container(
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
                              color: p.brightness == Brightness.dark
                                  ? p.background
                                  : p.surface,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: p.primaryAccent.withValues(alpha: .14),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: p.softGreenTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.auto_stories_rounded,
                            color: p.secondaryAccent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'read_story'.tr,
                            style: text.labelLarge?.copyWith(
                              color: p.primaryText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: p.buttonFill,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: p.onButton,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _ColorSwatch(
                        color: p.background,
                        label: 'Background',
                        borderColor: p.secondaryText.withValues(alpha: .36),
                      ),
                      const SizedBox(width: 8),
                      _ColorSwatch(
                        color: p.surfaceVariant,
                        label: 'Surface',
                        borderColor: p.secondaryText.withValues(alpha: .36),
                      ),
                      const SizedBox(width: 8),
                      _ColorSwatch(
                        color: p.primaryAccent,
                        label: 'Primary',
                        borderColor: p.onHighlight.withValues(alpha: .36),
                      ),
                      const SizedBox(width: 8),
                      _ColorSwatch(
                        color: p.secondaryAccent,
                        label: 'Secondary',
                        borderColor: p.onButton.withValues(alpha: .36),
                      ),
                    ],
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

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.label,
    required this.borderColor,
  });

  final Color color;
  final String label;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label color',
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('theme_swatch_${label.toLowerCase()}'),
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: borderColor),
          ),
        ),
      ),
    ),
  );
}
